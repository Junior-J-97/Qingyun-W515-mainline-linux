# W515 显示链路 Stage 29 专项修补与 Win11 冷备收尾报告

- 日期：2026-12-23 22:34 ~ 23:10 CST
- 工作目录：`<WORKSPACE>/display_lab_20261223/`
- 执行方式：`sudo -n systemd-inhibit --what=idle:sleep --who=OC-DisplayLab --why="W515 Display Pipeline Patching" --mode=block`
- 运行内核：`6.18.68-w515 #33`（保持运行；未部署 Stage29 Image）
- 结束状态：W515 保持开机运行；`win10-ltsc-arm64` 关闭；`win11-arm64` 关闭
- 红线遵守：未写 `/dev/sdc`、`/dev/sdd*`、`/mnt/Kylin_2403`；未改 `/var/backups/w515-golden/*`、`/boot/efi/w515/*`、`/etc/environment`；未重启 `sddm.service`

---

## 步骤 1：Win11 黄金冷备 + 正常 RGB 现场快照

### 1.1 win11-arm64 冷备
- 确认 `win11-arm64` 为 `关闭` 后执行：
  ```bash
  cp -v --sparse=always <LIBVIRT_IMAGES>/win11-arm64.qcow2 \
     <LIBVIRT_IMAGES>/win11-arm64.clean-base.qcow2
  sha256sum <LIBVIRT_IMAGES>/win11-arm64.clean-base.qcow2 \
     | tee <LIBVIRT_IMAGES>/win11-arm64.clean-base.qcow2.sha256
  ```
- 结果：
  ```text
  源盘：<LIBVIRT_IMAGES>/win11-arm64.qcow2  27G（26G 占用）
  冷备：<LIBVIRT_IMAGES>/win11-arm64.clean-base.qcow2 27G（26G 占用）
  SHA256：a5577eac6588ede3e17c93bfde2943eb636d5f04941714566e8766e7ebd35c40
  sha256 文件：<LIBVIRT_IMAGES>/win11-arm64.clean-base.qcow2.sha256
  ```
- 日志：`win11_clean_base_copy.log`；完成标记 `win11_clean_base_copy.done`

### 1.2 正常 RGB 基线快照
- 文件：`baseline_normal_rgb_snapshot.txt`（23,627 字节）
- 采集内容：
  - `/sys/kernel/debug/dri/0|1|2` 列表与映射；
  - `card1-Unknown-1 connected disabled`、`card2-HDMI-A-1 connected enabled`；
  - `/sys/kernel/debug/clk/clk_summary` 显示时钟相关；
  - dmesg 中 RCH3/DSS/simpledrm/panfrost/DRM 初始化日志；
  - 当前正常现场 `kirin_state`：
    ```text
    rch 2 layer 0 underflows 0
    dma addr 78e00000 stride 7680 ctrl 0x30 ch_ctl 0xf001
    dfc size 0x77f0437 fmt 0xa clip 0x0/0x1
    dp ldi ints 0x1c080 msk 0x1ffeb, dbuf 0 ch 0 flips 0
    ```
  - `dri/2/state`：主 plane `format=AR24 (DRM_FORMAT_ARGB8888)`、`output_format=RGB`。

---

## 步骤 2：隔离源码分支 + Patch 01 清理 simple-framebuffer

- 隔离源码树：`display_lab_20261223/src_tree/linux-6.18.68`
  - 来源：`overnight_lab_20261223/linux-6.18.68-w515-patched-src.tar.xz`（SHA256 `18b2c02e...`）
  - git 分支：`stage29-display-fix`
  - baseline commit：`22d811f baseline: 6.18.68-w515 patched source snapshot for Stage29`
- 实际 API 说明：本 6.18.68 内核使用 `<linux/aperture.h>` 的
  `aperture_remove_all_conflicting_devices(const char *name)`（驱动原有非 DP 路径已使用），
  不是任务书中假设的 `<drm/drm_aperture.h>` / `drm_aperture_remove_framebuffers(&driver)`；
  Patch 01 使用实际存在并已验证的内核 API，避免引入不存在的接口。
- 修改内容：
  - `kirin990_drv.c` 删除 DP 路径的“keeps simpledrm alive”特例，统一在
    `drm_dev_register()` 前调用 `aperture_remove_all_conflicting_devices(kirin_drm_driver.name)`，
    检查返回值并打印 `aperture: removed conflicting framebuffer devices (simpledrm/simple-framebuffer)`；
  - 预期部署后注销 `simple-framebuffer/simpledrm`（card1/Unknown-1 消失）。
- 补丁：`patches/0001-drm-kirin990-remove-simple-framebuffer-aperture.patch`
- git commit：`9a12ed4`

---

## 步骤 3：RCH3 双缓冲失败根因分析 + Patch 02

- 详细报告：`RCH3_AND_RGB_ROOT_CAUSE.md`
- 代码定位：`kirin_dp_dbuf_setup()`（`kirin990_drv.c`），`ch = KIRIN_DP_RCH = 3`（G0 通道），
  固件扫描通道 `k->ch = RCH2`。
- 失败读数：
  ```text
  DP: RCH3 double buffer setup failed
  (0x0/0x78e00000 ctl 0xf000 oen 0x102/0x102 sel 0xffffff2e/0xffffff2e clk 0x0/0xc),
  using single buffer
  ```
- 根因结论：
  1. UEFI 接管态仅使能 RCH2 对应的 MIF 通道（`MIF_CH2 CTRL0=1`，`MIF_CH3 CTRL0=0`）；
  2. RCH3 DMA 寄存器块不在当前接管态有效通道集合内：写 `DMA_DATA_ADDR0=0x78e00000`
     读回 `0x0`，写 `DMA_CH_CTL=0xf001` 读回 `0xf000`（`CH_CTL_EN` bit0 不保持），
     而 `MCTL_RCH_OV_OEN`/`OV0_SEL` 等 MCTL 字段可读回一致；
  3. 历史实验（2026-12-17，#91 镜像）曾尝试追加 `MIF_CH3 CTRL0 BIT(0)` + `MIF_CMD_RELOAD`，
     RCH3 仍无法保持地址/使能，并触发 `DP LDI underflow`/黑屏后回滚（HANDOVER §2.6.79）；
  4. 因此不能盲猜未知硬件位强制启用 RCH3；保持单缓冲 vblank 同步 blit 稳定方案。
- Patch 02 处理（不盲猜硬件位）：`patches/0002-drm-kirin990-diagnose-rch3-double-buffer-setup.patch`
  - 在 RCH3 失败路径追加详细诊断日志：`MIF_ENABLE`、`MIF_CH(RCH2)/CTRL0`、
    `MIF_CH(RCH3)/CTRL0|CTRL1`、`MIF_CMD_RELOAD`、`GLB_MODULE_CLK_SEL`、
    `MODULE_CORE_CLK_SEL`、`DMA_CH_CLK_SEL`、`DMA_FBCD_CTRL_GATE`、
    `DMA_CTRL`、`DFC_DISP_FMT`；
  - 行为保持自动回退单缓冲，功能零风险。
- git commit：`2e566bb`

---

## 步骤 4：Patch 03 显式重编程 DFC 格式

- 详细依据见 `RCH3_AND_RGB_ROOT_CAUSE.md` 第三节。
- 修改文件：`kirin990_drv.c`、`kirin990_drv.h`
- 关键内容：
  - 新增 `kirin_dfc_write_fmt()`：读取 `DFC_DISP_FMT`、清 `GENMASK(5,1)`、写入
    `dfc_fmt << 1`，写后读回校验，失败重试一次；仍不匹配则 `drm_warn` 打印 want/got/old；
  - 统一替换所有 DFC 写入路径：
    `kirin_rch_update()`、`kirin_layer_program()`、`kirin_dp_scan_setup()`、
    `kirin_dp_dbuf_setup()`；
  - `kirin_dp_scan_setup()` 记录 `scan_dfc_fmt`/`scan_dfc_valid` 并打印当前 DFC 格式；
  - 新增 `kirin_dp_dfc_force_reprogram()`，在 `kirin_crtc_atomic_enable()`（DP 管线）
    加 MCTL mutex 后强制再写当前 `scan_dfc_fmt` 并打印
    `DP: forced DFC format refresh on RCHn (dfc_fmt=...)`；
  - `kirin_plane_atomic_update()`（DP 路径）跟踪 `pinned_fourcc`，当主 framebuffer 格式
    变化时强制刷新 DFC 并打印 `DP: primary fb format now ..., forcing DFC refresh`；
  - 不改变正常扫描格式选择：仍保持 `(DMA_FMT=6, DFC_FMT=5)`（`DFC_DISP_FMT=0xa`），
    与当前正常 RGB 现场一致，避免颜色映射回归。
- 补丁：`patches/0003-drm-kirin990-force-reprogram-dfc-format-on-enable.patch`
- git commit：`57fe6e5`

---

## 步骤 5：Patch 04 多分辨率动态时钟 + 编译 Stage 29 候选内核

- 补丁：`patches/0004-drm-kirin990-multi-resolution-dynamic-timing.patch`
  - 基于午间已适配 `drm_mode_vrefresh(m)` 的 `multi-resolution-dynamic-timing.patch`；
  - 同时修复 `kirin990_dp_bind` missing-prototype 警告：`kirin990_dp.c` 增加
    `#include "kirin990_drv.h"`；
- 补丁依次合入并提交：`99087d4`（分支 `stage29-display-fix`）
- 编译环境：当前 `/proc/config.gz` 与隔离树 `.config` 一致；`make ARCH=arm64 olddefconfig` 无变更；
- 编译命令：`nice -n 10 ionice -c2 -n7 make ARCH=arm64 -j6 Image`
- 编译结果（`build_stage29.log`）：
  ```text
  build_rc=0
  errors=0
  新增 warnings=0；既有 hi6405 warnings=4（pga_widget/single_drv_widget/single_pga_widget）
  kirin990_dp_bind missing-prototype 警告已消失
  ```
- 产物：
  ```text
  文件：display_lab_20261223/Image-6.18.68-w515-stage29-rc1
  大小：33,012,224 字节
  SHA256：bd33addc37470e99ae7c4f4588ba9efd453442f2d4dc6b25df8bab5d292fbe9a
  仅保留在隔离实验目录，未部署到 /boot/efi/w515 或 /boot/w515
  ```
- 清理：`make ARCH=arm64 clean` 完成（`build_clean.log`）；源码树 2.0G；
  根分区 `/dev/sde5` 可用 11G（≥8G）；`<LIBVIRT_IMAGES>` 可用 73G。

---

## 步骤 6：最终红线核验

```text
golden Image 7a99c17c12de0bafb45f4f0725dab165ceb07e906a320b0c01ae6a383e3d3d13  OK
golden dtb   b1655d74507c59b939ca7072abe3cbf0cd58074621ad88b0079b66eaad08ddb8  OK
win10 clean-base 476e302f93a401d5a4de5f2d248dbd1917c0462b03500d64c2dfe1fe842e6d10 OK
win11 clean-base a5577eac6588ede3e17c93bfde2943eb636d5f04941714566e8766e7ebd35c40 OK（本次新建）
/boot/efi/w515/Image-6.18.68-w515 7900c80c... 未变
/boot/efi/w515/w515-6.18.68.dtb b1655d74... 未变
/sys/block/sdc/ro=1
/mnt/Kylin_2403 未挂载（未触碰）
win10-ltsc-arm64 关闭；win11-arm64 关闭
无残留编译进程；W515 保持开机运行
```

## 产物索引

```text
display_lab_20261223/
├── DISPLAY_LAB_REPORT.md
├── RCH3_AND_RGB_ROOT_CAUSE.md
├── baseline_normal_rgb_snapshot.txt
├── win11_clean_base_copy.log / .done / .rc
├── src_tree/linux-6.18.68/  (git branch stage29-display-fix, commits 22d811f..99087d4, clean)
├── patches/0001..0004-*.patch
├── build_stage29.log / build_clean.log / build.rc / build.done
├── Image-6.18.68-w515-stage29-rc1
├── Image-6.18.68-w515-stage29-rc1.sha256
├── hash_verify_final.log
├── make_patches.log / make_patches3.log
└── src_setup.log
```
