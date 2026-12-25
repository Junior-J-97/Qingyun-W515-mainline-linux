# W515 深夜无人值守综合研发晨间报告

- 任务日期：2026-12-22（夜间 01:24 ~ 01:40 CST）
- 运行模式：全程在 `sudo -n systemd-inhibit --what=idle:sleep --who=oc-overnight --why="W515 Overnight Lab"` 下执行
- 工作目录（WORKDIR）：`<WORKSPACE>/overnight_lab_20261222/`

---

## 一、阶段一：QEMU ITS 4KB 补丁编译与 KVM its=on / VirtIO-GPU 实测

### 1.1 独立源码与补丁编译（成功）

- 源码：Debian 13 QEMU `1:10.0.13+ds-0+deb13u1`（QEMU 10.0.13）
  - 目录：`qemu_its4k/qemu-10.0.13+ds/`
  - 补丁：`qemu_its4k/qemu-its-baser-4k.patch`
- 修改内容：`hw/intc/arm_gicv3_its.c` `gicv3_its_reset_hold()` 中 3 处 `GITS_BASER_PAGESIZE_64K` → `GITS_BASER_PAGESIZE_4K`（baser[0] Device / baser[1] Collection / baser[2] vPE）。
- 配置与构建：
  - `--target-list=aarch64-softmmu --enable-kvm --enable-virglrenderer --enable-opengl --enable-sdl --enable-spice --enable-slirp --disable-install-blobs --disable-docs --disable-guest-agent`
  - 依赖已安装：ninja/meson/pkg-config/glib/pixman/slirp/fdt/SDL2/virglrenderer/Spice/OpenGL/GBM 等。
  - `ninja -j8 qemu-system-aarch64` 成功（`BUILD_RC=0`）。
- 安装二进制：`/usr/local/bin/qemu-system-aarch64-its4k`
  - SHA256：`af447c694f078387c44f03dc2e9e2a083b77425a03d193bec5fe2d2d8ca97efb`
  - 原 `/usr/bin/qemu-system-aarch64` 保持未改（SHA256 `0d486b3cf5dc1242dff321c96eecd6fd9925c4d495879ae0bc95481a78080765`）。
- 功能检查：`-device virtio-gpu-gl-pci,help` / `virtio-gpu-pci,help` 可用；已链接 libvirglrenderer / libSDL2 / libspice-server / libepoxy / libgbm / libslirp。

### 1.2 KVM + its=on 突破验证（未突破；已定位真实阻断点）

- 独立叠加盘：`win10_re/overlay-its4k.qcow2`（backing 只读 `win10-ltsc-arm64.clean-base.qcow2`）
- 临时 vars：`win10_re/vars-its4k.fd`
- 测试命令参数：`/usr/local/bin/qemu-system-aarch64-its4k -machine virt-10.0,its=on,gic-version=3 -accel kvm -cpu host -smp 4 -m 4096 ...`
- 运行日志：`win10_re/kvm_its4k_run.log`、`win10_re/kvm_its4k_run2.log`、`win10_re/its4k2-gdb.txt`、`win10_re/its4k2-mem.txt`
- 实测结果（复测 `kvm_its4k_run2.log`）：
  - QEMU `info qtree`：`dev: arm-its-kvm, id ""` → KVM 模式使用内核 in-kernel ITS，**不走**我们补丁修改的 userspace `hw/intc/arm_gicv3_its.c`。
  - CPU0 18 秒时仍自旋：`PC=base+0x36ca30`（`HaliHaltSystem: b .`）、`ELR_EL1=base+0x208330`（`DbgBreakPointWithStatus: brk #0xf000`）、`ESR_EL1=0xf200f000`、`VBAR=base+0x203000`、`x30=base+0x492904`、`cpsr=0x600001c4`。
  - `KiBugCheckData @ base+0xc2e480 = [0x5c, 0x20737449 ("Its "), 0x1000, 0, 0]`。
  - 即同样触发 `HalpItsInitialize` 的 BugCheck 0x5C，随后经 `KiBugCheckDebugBreak`→`brk`→递归 BugCheck 0x1E→`KiBugCheckActive` halt 分支→`HaliHaltSystem` 自旋。
  - `kernel-irqchip=off` 尝试被 QEMU 拒绝：`KVM with kernel-irqchip=off does not support GICv3 emulation`。
- 真实根因补充：
  - KVM 模式的 GITS_BASER 由运行内核 `arch/arm64/kvm/vgic/vgic-its.c` 模拟；该文件明确写死 64KB：
    - `/* We support only one (ITS) page size: 64K */`
    - `vgic_sanitise_its_baser()` 强制 `GITS_BASER_PAGE_SIZE_64K`
    - `INITIAL_BASER_VALUE` 含 `GITS_BASER_PAGE_SIZE_64K`
    - 表大小/索引/扫描使用 `SZ_64K`，`vgic.h` 中 `KVM_ITS_L1E_ADDR_MASK = GENMASK_ULL(51,16)`
  - 当前宿主内核 `CONFIG_KVM=y`（内建），无法通过替换模块绕过；按红线本次未重启/未改生产源码树。
- 已生成宿主 KVM 修复草案：`kernel_lab/patches/kernel-vgic-its-4k-draft.patch`（同步修改 `vgic-its.c` 与 `vgic.h`，将 ITS 表页大小/掩码改为 4K；`PIDR4` page-size 编码与迁移 ABI 仍需后续完善验证）。
- 详细分析文档：`qemu_its4k/KVM_ITS4K_TEST_ANALYSIS.md`

### 1.3 VirtIO-GPU 3D/2D 验证

- 因 **its=on 在 KVM 下未成功进入 Windows**（前置条件未满足），本阶段未启动带 `virtio-gpu-gl-pci` 的 guest 实测，避免在未突破 ITS BugCheck 前产生无意义/误导入修复。
- 已确认补丁 QEMU 具备 `virtio-gpu-gl-pci` / `virtio-gpu-pci` 设备与 VirGL/SDL/Spice/OpenGL 支持；`win10_re/overlay-its4k.qcow2` 可继续保留用于后续验证。
- 后续顺序建议：维护窗口构建并启动带 KVM vgic-its 4K 补丁的新宿主内核 → KVM its=on 进入桌面 → 再在同一 overlay 上挂载 `virtio-gpu-gl-pci`（必要时配 `-display egl-headless`）+ `virtio-win.iso` 验证 MSI-X/设备管理器/3D。

---

## 二、阶段二：Debian_KDE 6.18.68 预研与补丁草案（仅草案，未部署）

全部产出位于 `kernel_lab/`，生产源码树未改动。

### 2.1 多分辨率动态适配（MEDIA1_CRG / DP LDI / DBUF）

- 文档：`kernel_lab/multi-resolution-analysis.md`
- 补丁草案：`kernel_lab/patches/multi-resolution-dynamic-timing.patch`
- 证据：`kernel_lab/evidence/dp_ldi_419.txt`、`dmesg_current_clock.txt`、`clk_summary_selected.txt`、`source_snapshots/`
- 核心发现：
  - W515 实际 media1 CRG 为 **0xE8601000**（不是 hi3670 主线的 0xE87ff000）。
  - `clk_edc0` 当前 **553,333,334 Hz**（PLL 1660MHz / 3）；`clk_mmbuf`/`clk_dss_axi_mm` 当前 **103,750,000 Hz**（1660/16）；`clk_ldi0` 是 19.2MHz 固定时钟，不是 DP 像素时钟。
  - 4.19 1080p 快照 DP_LDI0 `0x11c=0x12c(300)`、`0x120=0x109(265)`；`DBUF0 0x6e000=0x1fa400`、`0x6e004=0x437(1080-1)`。
  - 当前驱动动态模式切换未重编程 `clk_edc0`、水位硬编码 1080p、`kirin_primary_program()` 仍用 `fw_mode`。
  - 草案新增 `cur_mode`、模式变更路径、按 hdisplay 比例缩放水位、可选 `dp_dynamic_clk`（默认关闭），并修正 `kirin_primary_program()` 使用当前模式；待实机校准倍率/水位公式/DBUF_FR_HSIZE 语义。

### 2.2 完整 TCA 状态机与 USB 3.1 Gen1

- 文档：`kernel_lab/tca-state-machine-analysis.md`
- 补丁草案：`kernel_lab/patches/tca-state-machine-fix.patch`
- 核心缺口（对比原厂 4.19 反汇编）：
  - 原厂切换前对 **所有** mux 等待 `PSTATE == 0x00333333`（50×10ms），失败返回错误；当前仅在 `mux==NC` 时 poll 且超时只打 debug 日志，实测 `pstate=0x330033` 仍继续切换 → `sts=0x202` 超时。
  - 缺少 NC→DP4 特殊转换：`0x220` bit0 脉冲。
  - 缺少原厂 `0x228` DBG0 bits4/5 状态判定、组合上电末尾 `0x208=3`、`0x224` 8.6ms 保持时序。
  - 草案补齐 `cur_mux` 状态记录、全 P3 强制等待、NC→DP4 脉冲、上电收尾/延时与中断收尾；仍建议在隔离环境验证 USB3 SuperSpeed + DP 共存与 s2idle。

### 2.3 编译警告清理与 Waydroid GPU 预研

- 文档：`kernel_lab/warnings-analysis.md`
- 补丁草案：`kernel_lab/patches/warnings-cleanup.patch`
- 清理项：
  - `phy-kirin990-usb3.c` 4 处 `regulator_enable` 返回值忽略（并补全 vdd085/vdd18/clk_mmc_usbdp 的回滚与关闭）；
  - `kirin990_dp_bind` 缺少原型（补到 `kirin990_drv.h`，移除 drv.c 中重复 extern）；
  - `dw-dp.c` 的 `dw_dp_reset`、`dw_dp_link_disable` unused 警告（加 `__maybe_unused` 可回退保留）。
- Waydroid 文档：`kernel_lab/waydroid-hardware-gpu-test-plan.md`
  - 只读确认 `waydroid.prop` 已配 `ro.hardware.gralloc=gbm`、`gralloc.gbm.device=/dev/dri/renderD128`、`ro.hardware.egl=mesa`、`ro.hardware.vulkan=panfrost`；`waydroid-container.service` disabled/inactive。
  - 现有 `start-waydroid-x11.sh` 用 `weston --backend=x11 --renderer=pixman`（软件渲染），不是 GPU；文档给出 Plasma Wayland 下用 Weston Wayland 后端 + GL（Panfrost）的完整安全测试/清理/回滚步骤。

### 2.4 第三阶段目标 2/3 预扫描

- 文档：`audit/repo-sanitization-and-archive-plan.md`
- ISO 草案脚本：`audit/debian-arm64-iso-build-draft.sh`（`bash -n` 语法检查通过，未执行）
- 扫描原始记录：`audit/raw_scan.txt`
- 主要脱敏结论：
  - 必须排除：`install.wim`(3.65GB)、`win10-ltsc-arm64*.qcow2`(15GB/12GB)、`virtio-win.iso`(837MB)、Windows PE/PDB、各种源码压缩包/object/构建目录、第三方/原厂固件/DTS、个人 `.ssh`/`.bash_history`/`.config`。
  - 自研可发布内容仅保留 patches/configs/fixups/scripts/docs/iso/tools 白名单；
  - 项目文本扫描未发现自研脚本明文密钥，命中均来自上游内核测试文件；仍需对外发布前统一替换 `w515user`、`/home/w515user`、局域网 IP/MAC、主机名并二次 `git grep`。

### 2.5 补丁草案校验

4 个草案补丁均使用 `patch --dry-run -p1` 在 `kernel_lab/staging/a` 上通过校验；并完成顺序应用测试（multi-resolution + warnings + tca + vgic）无冲突。

---

## 三、阶段三：清理、基线核验与收尾

- 临时 QEMU/gdb/qemu-nbd：全部停止；残留 socket 已清理；最终进程检查 `no qemu/gdb/qemu-nbd processes`。
- 正式 VM `win10-ltsc-arm64`：已确认状态为 **关闭**（全程未启动）。
- 红线分区/文件：未触碰 `/dev/sdc`、`/dev/sdd*`、`/mnt/Kylin_2403`；未修改原厂 4.19 内核、`/vendor`、`/opt/kylin-*`。
- 正式基线 SHA256 复核（root 读取）：
  ```text
  7a99c17c12de0bafb45f4f0725dab165ceb07e906a320b0c01ae6a383e3d3d13  /boot/efi/w515/Image-6.18.68-w515
  7a99c17c12de0bafb45f4f0725dab165ceb07e906a320b0c01ae6a383e3d3d13  /var/backups/w515-golden/Image-6.18.68-w515-native-dss-final.golden
  ```
- 正式盘状态：
  - `win10-ltsc-arm64.clean-base.qcow2`：mtime `2026-12-19 05:56:28`，size `11877548032`，未修改；
  - `win10-ltsc-arm64.qcow2`：mtime `2026-12-22 00:58:07`，size `15076163584`，未修改。
- 原系统 QEMU 未改，独立二进制仅新增 `/usr/local/bin/qemu-system-aarch64-its4k`。
- `sync` 已在 W515 远端执行；最终按用户指令将执行 `sudo systemctl poweroff` 关闭 W515 宿主机，并在确认断电后对本机 Windows 执行定时关机。

---

## 四、交付物索引

```text
overnight_lab_20261222/
├── MORNING_REPORT.md
├── qemu_its4k/
│   ├── qemu-10.0.13+ds/                  # QEMU 10.0.13 独立源码
│   ├── build/                            # 独立构建目录
│   ├── qemu-its-baser-4k.patch           # QEMU ITS 4KB 页补丁
│   ├── configure.log / build.log / build_info.txt
│   └── KVM_ITS4K_TEST_ANALYSIS.md
├── win10_re/
│   ├── overlay-its4k.qcow2               # 独立叠加盘
│   ├── vars-its4k.fd
│   ├── kvm_its4k_run.log / kvm_its4k_run2.log
│   ├── its4k2-gdb.txt / its4k2-mem.txt
│   └── ...
├── kernel_lab/
│   ├── multi-resolution-analysis.md
│   ├── tca-state-machine-analysis.md
│   ├── warnings-analysis.md
│   ├── waydroid-hardware-gpu-test-plan.md
│   ├── patches/
│   │   ├── multi-resolution-dynamic-timing.patch
│   │   ├── tca-state-machine-fix.patch
│   │   ├── warnings-cleanup.patch
│   │   └── kernel-vgic-its-4k-draft.patch
│   ├── evidence/                         # 快照/日志/证据
│   └── staging/                          # 补丁 dry-run 校验副本
└── audit/
    ├── raw_scan.txt
    ├── repo-sanitization-and-archive-plan.md
    └── debian-arm64-iso-build-draft.sh
```
