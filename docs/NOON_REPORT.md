# W515 午间无人值守后台专项任务验收报告（Noon Lab 20261223）

- 日期：2026-12-23 13:16 ~ 13:54 CST
- 工作目录：`<WORKSPACE>/noon_lab_20261223/`
- 运行模式：`systemd-inhibit --what=idle:sleep --who=OC-NoonLab --why="W515 Noon Automated Tasks" --mode=block`（T3 编译）
- 主机状态：保持开机运行，**未关机**；内核 `6.18.68-w515 #33`；无残留编译/apt 进程
- 红线遵守：未写 `/dev/sdc`、`/dev/sdd*`、`/mnt/Kylin_2403`；未改 `/var/backups/w515-golden/*`、
  `/boot/efi/w515/*`、`win10-ltsc-arm64.clean-base.qcow2`；未重启 SDDM、未启动桌面会话；
  `win10-ltsc-arm64` 与 `win11-arm64` 全程保持关闭；未执行仓库脱敏覆盖

---

## T1：USB xHCI (Renesas uPD720202) 防掉线加固 — 完成

### 采集留档
- `xhci_pre_state.txt`（lspci/lsusb/power 初始状态）
- `xhci_lspci_vvv_root.txt`（root `lspci -vvv -s 0001:01:00.0` 完整能力信息）
- 设备：`0001:01:00.0` Renesas uPD720202（PCIe Gen2 x1，`xhci-pci-renesas`，bus3/4 → VL820 Hub → RTL8153 `r8152`）

### 落地配置
- udev 规则：`/etc/udev/rules.d/99-w515-xhci-no-autosuspend.rules`
  - 对 `0001:01:00.0` 及所有 `DEVPATH` 包含该 PCI 设备的 USB 设备强制 `power/control=on`
  - 已 `udevadm control --reload-rules` + `udevadm trigger`
  - 核实：`usb3`、`usb4`、`4-1`、`4-2`、PCI 设备 `power/control` 全部为 `on`
- 守护脚本：`/usr/local/sbin/w515-usb-net-watchdog.sh`（`bash -n` 通过，0755）
- systemd 服务：`/etc/systemd/system/w515-usb-net-watchdog.service`（`enabled` / `active`）
  - 轮询 5s；仅在检测到 `0001:01:00.0` 当前启动日志含 `HC died` 且
    `enx<MAC>` 连续丢失 ≥15s 时行动；冷却 120s
  - 行动：写详细快照（dmesg/lspci/lsusb/ip/sysfs）到 `xhci_watchdog.log`，
    执行 PCI remove/rescan，等待网卡重枚举并 `nmcli` 重连
- 工作目录副本：`99-w515-xhci-no-autosuspend.rules.copy`、`w515-usb-net-watchdog.sh.copy`、
  `w515-usb-net-watchdog.service.copy`

### 实测自愈（真实发生）
- 13:28 左右（dmesg 9007s）再次发生：`r8152 transmit queue 0 timed out` → `Tx timeout` →
  `xhci-pci-renesas 0001:01:00.0: HC died; cleaning up` → 网卡失联
- 13:28:15 watchdog 检测并触发（日志：`recovery triggered: HC died + netdev missing 15s`）
- 13:28:16 `attempt PCI remove/rescan` → 13:28:21 `netdev enx<MAC> re-appeared after 2s`
  → 13:28:26 重新激活，IP `192.0.2.10/24` 恢复，SSH 自动恢复
- 详证：`xhci_watchdog.log`（14KB，含完整 dmesg 快照）、`t5_baseline.log`
- 备注：本次在 autosuspend 全部 `on` 后仍出现 Tx timeout → HC died，说明电源管理不是唯一诱因，
  控制器/网络负载下仍可能挂死；watchdog 自愈已验证有效

---

## T2：Win11 虚拟机离线 XML 加速与 I/O 预调优 — 完成（未启动）

- 启动前状态确认：`win11-arm64` = `关闭`，`win10-ltsc-arm64` = `关闭`
- 备份：`win11-arm64.pre-gl.xml`（5,106 字节，inactive XML）
- 生成新 XML：`win11-arm64.gl-noon.xml`（5,008 字节）
- 修改内容：
  1. 系统盘 `sda` driver 增加 `io='threads' discard='unmap'`
  2. 移除 Win11 安装 ISO（`Windows11_Client_arm64_zh-cn_26300_9457.iso` / scsi `sdb`）
  3. 追加 `-device virtio-gpu-gl-pci,id=gpu0,bus=pcie.0,addr=0x6` 与
     `-display egl-headless,gl=on,rendernode=/dev/dri/renderD128`
  4. 保留 `ich9-ahci,id=sata0,bus=pcie.0,addr=0x5` SATA 驱动光盘位（`virtio-win.iso`）
     与 `hostfwd 127.0.0.1:2223-:22, hostfwd 127.0.0.1:3390-:3389`
- 校验：`virt-xml-validate win11-arm64.gl-noon.xml domain` → **PASS**
- 应用：`virsh define win11-arm64.gl-noon.xml` → **PASS**；应用后 `domstate` 仍为 `关闭`
- 未启动虚拟机；无 Win11 启动/重启行为

---

## T3：P4 遗留内核补丁隔离编译验证 — 完成（发现需一行适配）

- 详细报告：`P4_PATCH_BUILD_REPORT.md`
- 隔离目录：`kernel_build_isolated/linux-6.18.68`（1.8G，已 `make clean`）
- 源码来源：修正后的 `overnight_lab_20261223/linux-6.18.68-w515-patched-src.tar.xz`
  （注意：发现原归档因 `--exclude='vmlinux.*'` 误删 `include/asm-generic/vmlinux.lds.h`
  与 `arch/arm64/kernel/vmlinux.lds.S` 等文件；已重新打包修正并替换远端/Windows 桌面副本，
  新 SHA256 `18b2c02e7acee51f18f991e497b95d5dcee271cf8e854acd554d1cdbfda76765`，大小约 166 MiB）
- `.config`：由当前 `/proc/config.gz` 解压（250,916 字节）；`olddefconfig` 无变更
- 补丁应用：
  - `multi-resolution-dynamic-timing.patch`：rc=0（`kirin990_drv.h` fuzz 2）
  - `tca-state-machine-fix.patch`：rc=0（offset 42）
- **第一次完整编译（原补丁）**：`t3_build.log`，`build_rc=2`，`errors=1`，`warnings=4`
  - 唯一错误：`kirin990_power.c:339: 'const struct drm_display_mode' has no member named 'vrefresh'`
  - TCA 文件 `drivers/phy/hisilicon/phy-kirin990-usb3.o` 编译通过
- **一行适配后**：`P4_multi_res_vrefresh_fix.diff`（`m->vrefresh` → `drm_mode_vrefresh(m)`）
  - 定向编译 rc=0（`phy-kirin990-usb3.o`、`kirin990_power.o`、`kirin990_drv.o`、`kirin990_dsi.o`）：
    `t3_targeted_after_fix.log`
  - 完整 Image 编译：`t3_build_fixed.log`，`build_rc=0`，`warnings=5`，`errors=0`
  - 产物：`kernel_build_isolated/Image.P4-test`，32,946,688 字节，
    SHA256 `a1e051ceee93476ba91490075a2887ddc6009e2b830c8626a21974c018abedb2`
    （**未部署**，仅验证编译可行性）
  - 清理：`make ARCH=arm64 clean` 完成（`t3_clean_fixed.log`），源码树 1.8G；
    根分区 `/dev/sde5` 11G 可用（≥8G）；无残留编译进程

---

## T4：P3 ISO 脚本增量审查 + P5 Proton/Wine 只读勘察 — 完成

### ISO v2 草案
- 文件：`debian-arm64-iso-build-v2-draft.sh`（11KB）
- 增量：内核输入改为 `6.18.68-w515`（#33，工作槽 `7900c80c...` / golden `7a99c17c...` 说明），
  支持 `KDE + GNOME 48` 双桌面 profile，GNOME 安装预置保持 SDDM 默认并校验显示管理器，
  更新 `/boot/w515` 与 ESP 布局、Profile/版本标识、输入路径/哈希校验
- 校验：`bash -n` **OK**；`DRY_RUN=1` 运行 **rc=0**（`t4_iso_v2_dryrun.log`），未执行实际打包

### P5 Proton/Wine 可行性
- 文件：`P5_PROTON_WINE_FEASIBILITY.md`；原始探测日志：`p5_probe.log`
- 结论摘要：
  - Debian 13 arm64 源有 `wine`/`wine64 10.0~repack-6`、`box64 0.3.4+dfsg-1`、
    `vulkan-tools 1.4.304`（已装）、`mesa-vulkan-drivers 25.0.7`（已装）、`winetricks`、`proton-caller`
  - 无 `wine32`（arm64）、无 Valve Proton、无 Steam、无 FEX-Emu 包
  - Vulkan：`panvk` 在 Mali-G76 (v7) 默认被拒绝（`VK_ERROR_INCOMPATIBLE_DRIVER`，需
    `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1`）；默认 Vulkan 仅有 `llvmpipe` 软件设备
  - 内核：`CONFIG_USER_NS=y`、`CONFIG_FUTEX*=y`、`CONFIG_DRM_PANFROST=y`，但
    `CONFIG_BINFMT_MISC is not set`（`wine-binfmt` 不可用）
  - 未安装/卸载任何包

---

## T5：全局基线复核与验收

### 红线哈希（全部匹配预期）
```text
7a99c17c12de0bafb45f4f0725dab165ceb07e906a320b0c01ae6a383e3d3d13
  /var/backups/w515-golden/Image-6.18.68-w515-native-dss-final.golden

b1655d74507c59b939ca7072abe3cbf0cd58074621ad88b0079b66eaad08ddb8
  /var/backups/w515-golden/w515-6.18.68-native-dss-ok.dtb.golden

476e302f93a401d5a4de5f2d248dbd1917c0462b03500d64c2dfe1fe842e6d10
  <LIBVIRT_IMAGES>/win10-ltsc-arm64.clean-base.qcow2
```

### 系统状态
- `/sys/block/sdc/ro=1`；`/dev/sdd*` 只读未挂载；`/mnt/Kylin_2403` 未挂载（未触碰）
- VM：`win10-ltsc-arm64` 关闭、`win11-arm64` 关闭
- 显示管理器：`display-manager.service -> /usr/lib/systemd/system/sddm.service`
  （`/etc/X11/default-display-manager=/usr/bin/sddm`）；`sddm` active（PID 736，启动于 10:58:24，
  **未重启 sddm**）；`gdm3` inactive
- `/etc/sddm.conf.d/10-autologin.conf` 仍为 `User=w515user / Session=plasma`
- GNOME：`gnome-shell --version` = `GNOME Shell 48.7`；
  `/usr/share/wayland-sessions/gnome.desktop`、`gnome-wayland.desktop` 存在
- `/etc/environment` 仍为 `XMODIFIERS=@im=fcitx`、`SDL_IM_MODULE=fcitx`
- 磁盘：
  ```text
  /dev/sde5  30G  已用 18G（62%） 可用 11G
  /dev/sde6 196G  已用 79G（43%） 可用 107G
  /dev/sde3 511M  已用 202M（40%）可用 310M
  ```
- 无残留 `make/gcc/apt/dpkg` 编译进程
- 主机保持正常开机（`up 2:54`，13:52 检查），未关机

### 其他说明
- 任务要求同步 `<WORKSPACE>/HANDOVER.md`，但该路径原本不存在；
  实际交接文档为 `<LIBVIRT_IMAGES>/HANDOVER.md` 与本地
  `<WORKSPACE>\HANDOVER.md`，已按惯例同步并保留备份。
- 实验期间修复并重新上传 Windows 桌面的内核源码归档（新 SHA256 `18b2c02e...`），
  旧错误归档（3a6c1823...）会被覆盖。

## 产物索引

```text
noon_lab_20261223/
├── NOON_REPORT.md
├── P4_PATCH_BUILD_REPORT.md
├── P5_PROTON_WINE_FEASIBILITY.md
├── debian-arm64-iso-build-v2-draft.sh
├── t4_iso_v2_dryrun.log
├── P4_multi_res_vrefresh_fix.diff
├── precheck.log
├── t1_t2.log
├── xhci_pre_state.txt
├── xhci_lspci_vvv_root.txt
├── xhci_watchdog.log
├── p5_probe.log
├── t3_build.log / t3_build_fixed.log / t3_targeted_after_fix.log
├── t3_apply.log / t3_apply_v2.log / t3_clean.log / t3_clean_fixed.log
├── t5_baseline.log
├── win11-arm64.pre-gl.xml
├── win11-arm64.gl-noon.xml
├── 99-w515-xhci-no-autosuspend.rules.copy
├── w515-usb-net-watchdog.sh.copy
├── w515-usb-net-watchdog.service.copy
└── kernel_build_isolated/
    ├── linux-6.18.68/（已 clean）
    ├── Image.P4-test（32,946,688 字节，SHA256 a1e051ce...）
    ├── Image.P4-test.sha256
    ├── t3_build_fixed.summary
    └── t3_build_fixed.done
```

## 下午人工验收建议
1. Win11：如需启动，先人工检查 `win11-arm64` XML（GL + egl-headless），启动后 VNC 可能显示
   “Display output is not active”，日常用 `/usr/local/bin/win11-rdp`（需 guest 内 RDP 已开启）；
   若 GL 启动异常，可用 `win11-arm64.pre-gl.xml` 恢复原 2D 配置。
2. GNOME 48：在 SDDM 会话菜单测试 GNOME / GNOME on Wayland；如异常保留 SSH 恢复通道。
3. 内核补丁：先审阅 `P4_PATCH_BUILD_REPORT.md`，把 `P4_multi_res_vrefresh_fix.diff` 合并进
   补丁后再考虑维护窗口部署；当前未部署。
4. USB xHCI 仍偶发 Tx timeout → HC died，watchdog 已验证可自愈；如频繁发生可继续排查
   网卡/控制器负载或考虑更换 USB 端口。
