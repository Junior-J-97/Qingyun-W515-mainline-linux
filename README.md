# W515 Linux 6.18.68 Hardware Enablement / W515 Linux 6.18.68 硬件适配

A sanitized open-source collection of out-of-tree Linux 6.18.68 (arm64) porting patches, device-tree fixups, configuration fragments, system integration scripts and engineering notes for the Kirin 990 based W515 platform.

面向 Kirin 990 平台 W515 的脱敏开源资料集合，包含平台适配 Linux 6.18.68 (arm64) 内核补丁、设备树 fixup、内核配置片段、系统集成脚本与工程文档。

> This repository contains no vendor firmware, Windows VM images, ISO files,
> proprietary binaries or private credentials.
> 本仓库不包含原厂闭源固件、Windows 虚拟机镜像、ISO 镜像、专有二进制或私有凭据。

---

## Hardware Support Matrix / 硬件支持矩阵

| Subsystem / 子系统 | Status / 状态 | Notes / 说明 |
| --- | --- | --- |
| SoC / CPU | Working / 可用 | Kirin 990, arm64, 8 cores |
| GPU | Working / 可用 | Mali-G76 via Panfrost; adaptive shader-core mask |
| Display output / 显示输出 | Working / 可用 | DP/panel path via UEFI takeover; physical link fixed at 1920x1080@60 |
| RGB colour correction | Working / 可用 | Stage30-RC5 joint DFC/FB R/B byte-order adaptive software swap |
| Logical multi-resolution | Working (software) / 可用（软件） | 1600x900, 1366x768, 1280x720, 1024x768 rendered logically and fixed-point scaled to the 1080p scanout buffer |
| USB xHCI | Working / 可用 | Renesas uPD720202 runtime-PM udev rule included |
| USB Ethernet | Working / 可用 | RTL8153 watchdog script/systemd service included |
| Storage / 存储 | Working / 可用 | Kernel configuration includes UFS/eMMC/SATA/NVMe support used by W515 |
| Audio / PCIe / Wi-Fi-BT | Partial / 部分 | Fragments provided; Wi-Fi/BT depends on external firmware not included here |
| Suspend / s2idle display resume | Not complete / 未完成 | Requires a full from-reset display power-up sequence |

### Display pipeline summary / 显示链路摘要

- **Stage30-RC5 (joint-XOR RGB correction)**: reads the hardware DFC format
  read-only and combines it with the source framebuffer fourcc; R/B bytes are
  swapped only when the two byte orders differ. No extra hardware register
  writes are added.
- **Stage31 (software scaler)**: keeps the DSS DP LDI/DBUF/MEDIA1_CRG hardware
  raster fixed at 1920x1080@60 while exporting standard logical modes via the DP
  connector. Non-1080p frames are resampled with a 16.16 fixed-point
  nearest-neighbour mapper into the pinned 1080p scanout buffer.
- **Stage31-RC2 (DPTX fix)**: sets `skip_link_train = true` so `dw-dp` does not
  reprogram DPTX `VIDEO_CONFIG*` during logical mode changes. Without this,
  DPTX follows the logical timing while DSS stays at 1080p, causing a black
  screen for all non-1080p logical modes.

## Repository Layout / 仓库结构

```text
kernel/patches/stage1-28/   Historical self-authored bring-up and feature patches
kernel/patches/stage29/     Stage29 display diagnostics and multi-resolution study
kernel/patches/stage30/     Stage30 final joint-XOR RGB correction patch
kernel/patches/stage31/     Stage31 software scaler + Stage31-RC2 DPTX fix
kernel/configs/             6.18.68-w515 config and kernel config fragments
kernel/dts/fixups.d/        W515 device-tree fixups
scripts/                    udev rule, xHCI autosuspend, USB net watchdog, Xorg setup
iso/                        Historical ISO build draft (configuration reference only)
docs/                       Sanitized architecture, display and engineering notes
```

## Build Guide / 编译说明

Prerequisites: an arm64 Linux host (or cross toolchain) with GNU make, GCC 14
compatible aarch64 toolchain, bison, flex, bc, openssl and standard kernel build
dependencies.

```bash
# 1. Start from Linux 6.18.68 source tree (arm64)
#    从 Linux 6.18.68 源码树开始（arm64）
cp kernel/configs/6.18.68-w515.config .config

# 2. Apply the final Stage30 + Stage31 patches on top of the Stage1-29 tree
#    在已包含 Stage1-29 变更的树上应用 Stage30/Stage31 最终补丁
#    git apply kernel/patches/stage30/stage30_rgb_fix.patch
#    git apply kernel/patches/stage31/0001-drm-kirin990-stage31-software-scaler.patch
#    git apply kernel/patches/stage31/0002-drm-kirin990-stage31-rc2-skip-link-train.patch

# 3. Build the kernel Image with the exact release string
#    使用精确 release 字符串编译内核 Image
export LOCALVERSION=
make ARCH=arm64 olddefconfig
make ARCH=arm64 -j"$(nproc)" Image

# 4. Verify the release string (must be exactly 6.18.68-w515, no '+' suffix)
#    校验 release 字符串（必须严格为 6.18.68-w515，无 '+' 后缀）
cat include/config/kernel.release
```

The device-tree fixups under `kernel/dts/fixups.d/` are reference overlays for a
post-firmware DT approach; review them against your own firmware DT before use.

## Installation / 安装说明

1. Back up the existing boot image and DTB on the ESP.
2. Copy the newly built `arch/arm64/boot/Image` to the ESP kernel path used by
   your GRUB entry (for example `/boot/efi/w515/Image-6.18.68-w515`).
3. Keep the DTB, initrd and GRUB default entry unchanged unless you have
   explicitly prepared a rollback entry.
4. Reboot only during a controlled maintenance window and have a serial or
   recovery path available.

Never write vendor TEE, firmware or read-only vendor partitions from this
project.

## Known Limitations / 已知限制

- The physical display raster is intentionally fixed at 1920x1080@60. Logical
  modes smaller than 1080p are upscaled by CPU software; non-integer scaling
  (1.5x for 720p, 1.405x for 1366x768) makes small fonts and icons look soft.
- 1024x768 (4:3) is stretched to the 16:9 1080p scanout buffer.
- The display blitter currently uses a single pinned buffer with a vblank-driven
  CPU copy (~8.3 MB per 1080p frame), not hardware RCH3 double buffering.
- True hardware mode switching (MEDIA1_CRG/LDI/DPTX/bridge timing change),
  hot-plug/EDID re-negotiation and s2idle display resume are not yet complete.
- The display path relies on the UEFI-initialized DPTX/DSS state; a complete
  independent cold-boot power/reset sequence is still documented as future work
  in `docs/KIRIN990_DSS_ARCHITECTURE.md`.

## Sanitization / 脱敏说明

All personal usernames, hostnames, LAN addresses, MAC addresses, local
filesystem paths and credential-like strings were removed or replaced with
generic placeholders. Files were audited with a zero-tolerance regular
expression check; see the release audit report supplied alongside this archive.
Do not add private hostnames, IP addresses, keys or vendor binaries when
publishing derived snapshots.

## License / 许可证

Kernel patches and kernel-compatible code are provided under **GPL-2.0-only**
(kernel compatible). See `LICENSE` for the GNU General Public License v2 text.
QEMU-related patches follow GPL-2.0. Debian packaging and ISO build scripts are
configuration/build recipes; verify third-party licenses before publishing
binary artifacts.

## Acknowledgements / 致谢

Special thanks to **[@liuwang97](https://github.com/liuwang97)** and the **[linux-l410](https://github.com/liuwang97/linux-l410)** / **[l410-mainline](https://github.com)** projects for Huawei Qingyun L410 (Kirin 990). The Kirin 990 base driver framework (`kirin990-dss`, `hisi-vdec`, `ufs-kirin`, `dwc3-kirin990`, `hi6405`, `L410INIT` initramfs, and DT fixup workflow) originated from that upstream work and made this W515 desktop port possible.

Thanks also to the Linux kernel, Debian, KDE Plasma, Mesa/Panfrost, QEMU, and broader open-source hardware-enablement communities whose documentation and code supported this project. All third-party trademarks remain the property of their respective owners.

特别感谢 **[@liuwang97](https://github.com/liuwang97)** 及其开源项目 **[linux-l410](https://github.com/liuwang97/linux-l410)** 与 **[l410-mainline](https://github.com)**（华为擎云 L410 主线内核适配）。本项目所使用的麒麟 990 基础驱动框架（包括 `kirin990-dss`、`hisi-vdec`、`ufs-kirin`、`dwc3-kirin990`、`hi6405`、`L410INIT` 早期引导及设备树 fixup 机制）均承接自该上游工作，在此基础上完成了针对华为擎云 W515 台式机平台的显示链路、虚拟化与外设适配。

同时感谢 Linux 内核、Debian、KDE Plasma、Mesa/Panfrost、QEMU 以及广大开源硬件适配社区提供的代码与文档支持。所有第三方商标均归其各自所有者所有。
