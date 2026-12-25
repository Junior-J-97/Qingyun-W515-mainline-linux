#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
#
# W515 Debian ARM64 Live/Installer ISO — 修订草案 v2（Noon Lab 20261223）
# 基于 overnight_lab_20261222/audit/debian-arm64-iso-build-draft.sh 增量修订：
#   - 内核镜像输入更新为当前 #33 6.18.68-w515（可指定 Image / dtb / initrd 源路径与校验）
#   - 桌面配置支持 KDE + GNOME 48 双会话（GNOME 以 gnome-core 安装，保留 SDDM 默认）
#   - 明确 /boot/w515 与 ESP 布局、镜像文件清单、版本标识与构建前检查
#   - 保持 DRY_RUN=1 默认，仅用于方案审阅与 bash -n 语法校验，不实际打包
#
# 仍为草案：需要发布者提供已授权固件/内核输入，并在维护窗口确认 mount/chroot 后执行。
set -euo pipefail

DRY_RUN="${DRY_RUN:-1}"
ARCH="arm64"
SUITE="trixie"
MIRROR="${MIRROR:-https://mirrors.tuna.tsinghua.edu.cn/debian}"
WORK="${WORK:-/var/tmp/w515-iso-v2-draft}"
RELEASE_DIR="${RELEASE_DIR:-$WORK/release-input}"
ISO_NAME="${ISO_NAME:-w515-debian-${SUITE}-arm64-${KERNEL_TAG:-6.18.68}-v2-draft.iso}"
KERNEL_TAG="${KERNEL_TAG:-6.18.68-w515}"
KERNEL_VER_STR="${KERNEL_VER_STR:-6.18.68-w515 #33}"

# 发布输入（必须由发布者准备/审查，禁止直接指向 qcow2/Windows 目录或红线分区）
KERNEL_IMAGE="${KERNEL_IMAGE:-$RELEASE_DIR/Image-${KERNEL_TAG}}"
KERNEL_DTB="${KERNEL_DTB:-$RELEASE_DIR/w515-${KERNEL_TAG}.dtb}"
INITRD="${INITRD:-$RELEASE_DIR/initrd.img}"
# 可选：预期哈希为空则只记录，不阻断 dry-run
KERNEL_SHA256="${KERNEL_SHA256:-}"
DTB_SHA256="${DTB_SHA256:-}"

# 桌面配置：kde（默认，与当前系统一致）+ gnome（GNOME 48，gnome-core，保持 SDDM）
DESKTOP_PROFILE="${DESKTOP_PROFILE:-kde+gnome}"
INCLUDE_RECOVERY_TOOLS="${INCLUDE_RECOVERY_TOOLS:-1}"

log() { printf '[iso-v2-draft] %s\n' "$*"; }
die() { printf '[iso-v2-draft] ERROR: %s\n' "$*" >&2; exit 1; }
run() {
    if [ "$DRY_RUN" = "1" ]; then
        printf '[dry-run] %q ' "$@"; printf '\n'
    else
        "$@"
    fi
}

check_safety() {
    [ "$(id -u)" -eq 0 ] || [ "$DRY_RUN" = "1" ] || die "需要 root 执行（或先 DRY_RUN=1 审阅）"
    case "$WORK" in
        ""|"/"|"/dev"|"/boot"|"/etc"|"<LIBVIRT_IMAGES>") die "非法 WORK=$WORK" ;;
    esac
    [ -d "$WORK" ] || run mkdir -p "$WORK"
    case "$WORK" in
        <LIBVIRT_IMAGES>/win10*|/mnt/Kylin_2403*|/dev/sd*) die "禁止在正式 VM/红线分区路径构建" ;;
    esac
    for f in "$KERNEL_IMAGE" "$KERNEL_DTB" "$INITRD"; do
        if [ ! -f "$f" ]; then
            if [ "$DRY_RUN" = "1" ]; then
                log "缺少发布输入: $f（dry-run 继续审阅）"
            else
                die "缺少发布输入: $f（真实执行前必须提供）"
            fi
        fi
    done
    if [ -n "$KERNEL_SHA256" ] && [ -f "$KERNEL_IMAGE" ]; then
        echo "$KERNEL_SHA256  $KERNEL_IMAGE" | sha256sum -c --quiet || die "KERNEL_IMAGE SHA256 不匹配"
    fi
    if [ -n "$DTB_SHA256" ] && [ -f "$KERNEL_DTB" ]; then
        echo "$DTB_SHA256  $KERNEL_DTB" | sha256sum -c --quiet || die "KERNEL_DTB SHA256 不匹配"
    fi
}

install_build_tools_note() {
    cat <<'EOF'
所需构建工具（Debian 13 宿主机，仅审阅，不在此自动安装）：
  debootstrap 或 mmdebstrap（推荐 mmdebstrap）
  squashfs-tools xorriso mtools dosfstools grub-efi-arm64-bin grub-common
  qemu-system-arm / qemu-utils（仅用于后续验证 ISO 引导，可选）
  gpgv debian-archive-keyring
桌面包：
  KDE：kde-plasma-desktop plasma-workspace sddm konsole
  GNOME 48：gnome-core（1:48+2，--no-install-recommends；需 debconf 预置保持 SDDM）
注意：
  - GNOME 安装会拉入 gdm3 作为硬依赖，必须预置 shared/default-x-display-manager=sddm
    并在安装后校验 /etc/systemd/system/display-manager.service -> sddm.service。
  - W515 内核当前为 6.18.68-w515 #33（工作槽 Image SHA256 7900c80c...；
    golden 冷备 7a99c17c...）。发布输入应明确选择并校验。
  - 不得打包 Windows 镜像、厂商闭源固件/驱动、PDB 或 qcow2。
EOF
}

preseed_sddm() {
    local root="$WORK/rootfs"
    # 若同时安装 GNOME 48，需要保持 SDDM 默认，避免 gdm3 接管
    run chroot "$root" /bin/sh -c \
        'printf "%s\n" "shared/default-x-display-manager select sddm" \
         "gdm3 shared/default-x-display-manager select sddm" \
         "gdm3 daemon_restart boolean false" \
         "gdm3 start-on-install boolean false" | debconf-set-selections'
}

build_rootfs() {
    local root="$WORK/rootfs"
    run mkdir -p "$root"
    # 推荐 mmdebstrap；若只有 debootstrap 可替换此行
    run mmdebstrap --arch="$ARCH" --variant=minbase \
        --components="main,contrib,non-free-firmware" \
        --include="systemd,systemd-sysv,live-boot,locales,console-setup,ca-certificates,sudo,openssh-server,iproute2,pciutils,usbutils,less,vim-tiny" \
        "$SUITE" "$root" "$MIRROR"
    # 极简 Recovery 底座：调试/维护工具（可裁剪）
    if [ "$INCLUDE_RECOVERY_TOOLS" = "1" ]; then
        run chroot "$root" /bin/sh -c \
            'apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
             linux-image-arm64 firmware-linux-free initramfs-tools parted e2fsprogs ntfs-3g \
             openssh-server sudo vim-tiny less pciutils usbutils'
    fi
    # KDE 桌面（与当前 Debian_KDE 基线一致）
    case "$DESKTOP_PROFILE" in
        kde|kde+gnome)
            run chroot "$root" /bin/sh -c \
                'DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
                 kde-plasma-desktop plasma-workspace sddm konsole'
            ;;
    esac
    # GNOME 48（新增；与 KDE 共存，SDDM 会话菜单可选 GNOME / GNOME on Wayland）
    case "$DESKTOP_PROFILE" in
        gnome|kde+gnome)
            preseed_sddm
            run chroot "$root" /bin/sh -c \
                'DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a \
                 apt-get install -y --no-install-recommends gnome-core'
            # 安装后校验：SDDM 仍为默认，gdm3 不接管
            run chroot "$root" /bin/sh -c \
                'readlink -f /etc/systemd/system/display-manager.service | grep -q sddm.service \
                 && test "$(cat /etc/X11/default-display-manager)" = /usr/bin/sddm'
            ;;
    esac
    # 清理包缓存，减少镜像体积
    run chroot "$root" /bin/sh -c 'apt-get clean; rm -rf /var/lib/apt/lists/*'
}

install_w515_kernel() {
    local root="$WORK/rootfs"
    if [ "$DRY_RUN" = "1" ]; then
        for f in "$KERNEL_IMAGE" "$KERNEL_DTB" "$INITRD"; do
            [ -f "$f" ] || log "dry-run: 发布输入暂缺 $f（真实执行前需提供）"
        done
    else
        [ -f "$KERNEL_IMAGE" ] || die "KERNEL_IMAGE 不存在: $KERNEL_IMAGE"
        [ -f "$KERNEL_DTB" ] || die "KERNEL_DTB 不存在: $KERNEL_DTB"
        [ -f "$INITRD" ] || die "INITRD 不存在: $INITRD"
    fi
    run install -D -m 0644 "$KERNEL_IMAGE" "$root/boot/w515/Image-${KERNEL_TAG}"
    run install -D -m 0644 "$KERNEL_DTB" "$root/boot/w515/w515-${KERNEL_TAG}.dtb"
    run install -D -m 0644 "$INITRD" "$root/boot/w515/initrd.img"
    # boot.cfg 兼容 W515 引导脚本思路
    run sh -c "cat > '$root/boot/w515/boot.cfg' <<EOF
W515 kernel ${KERNEL_VER_STR}
linux /boot/w515/Image-${KERNEL_TAG} root=/dev/ram0 rw live-media=/dev/sr0 boot=live quiet
initrd /boot/w515/initrd.img
devicetree /boot/w515/w515-${KERNEL_TAG}.dtb
EOF"
    # 注意：W515 的 combo PHY 固件等若未获再分发许可，不得放入 ISO；
    # 需要时让用户把授权固件放到 release-input 并在首次启动脚本中安装。
}

make_squashfs_and_initrd() {
    local root="$WORK/rootfs" out="$WORK/image"
    run mkdir -p "$out/live" "$out/boot/w515"
    run mksquashfs "$root" "$out/live/filesystem.squashfs" -comp zstd -noappend
    run cp -f "$INITRD" "$out/boot/w515/initrd.img"
    run cp -f "$KERNEL_IMAGE" "$out/boot/w515/Image-${KERNEL_TAG}"
    run cp -f "$KERNEL_DTB" "$out/boot/w515/w515-${KERNEL_TAG}.dtb"
    run cp -f "$WORK/rootfs/boot/w515/boot.cfg" "$out/boot/w515/boot.cfg"
}

make_efi_boot_image() {
    local out="$WORK/image"
    run mkdir -p "$out/EFI/BOOT" "$WORK/efi-staging"
    if [ "$DRY_RUN" = "1" ]; then
        log "dry-run: 将生成 $WORK/grub.cfg (menuentry KDE+GNOME + Recovery, kernel ${KERNEL_TAG})"
    else
        cat > "$WORK/grub.cfg" <<EOF
set timeout=5
set default=0
menuentry "W515 Debian ARM64 ${SUITE} (KDE + GNOME, ${KERNEL_VER_STR})" {
    linux /boot/w515/Image-${KERNEL_TAG} root=/dev/ram0 rw live-media=/dev/sr0 boot=live quiet
    devicetree /boot/w515/w515-${KERNEL_TAG}.dtb
    initrd /boot/w515/initrd.img
}
menuentry "W515 Recovery (minimal shell)" {
    linux /boot/w515/Image-${KERNEL_TAG} root=/dev/ram0 rw boot=live single
    devicetree /boot/w515/w515-${KERNEL_TAG}.dtb
    initrd /boot/w515/initrd.img
}
EOF
    fi
    run grub-mkstandalone -O arm64-efi \
        -o "$WORK/efi-staging/BOOTAA64.EFI" \
        "boot/grub/grub.cfg=$WORK/grub.cfg"
    run cp -f "$WORK/efi-staging/BOOTAA64.EFI" "$out/EFI/BOOT/BOOTAA64.EFI"
    run dd if=/dev/zero of="$WORK/efiboot.img" bs=1M count=64 status=none
    run mkfs.vfat -F 32 -n W515EFI "$WORK/efiboot.img"
    run mmd -i "$WORK/efiboot.img" ::/EFI ::/EFI/BOOT
    run mcopy -i "$WORK/efiboot.img" "$out/EFI/BOOT/BOOTAA64.EFI" ::/EFI/BOOT/BOOTAA64.EFI
    run cp -f "$WORK/grub.cfg" "$out/boot/grub/grub.cfg"
}

make_iso() {
    local out="$WORK/image" iso="$WORK/$ISO_NAME"
    run xorriso -as mkisofs -R -J -joliet-long -l \
        -V "W515_DEBIAN_ARM64" \
        -e efiboot.img -no-emul-boot -isohybrid-gpt-basdat \
        -o "$iso" "$out"
    if [ "$DRY_RUN" = "1" ]; then
        log "dry-run: 将生成 $iso.sha256"
    else
        sha256sum "$iso" > "$iso.sha256"
    fi
    log "ISO 完成: $iso（真实执行后请核对 .sha256）"
}

main() {
    check_safety
    log "DRY_RUN=$DRY_RUN WORK=$WORK SUITE=$SUITE ARCH=$ARCH PROFILE=$DESKTOP_PROFILE KERNEL=${KERNEL_VER_STR}"
    install_build_tools_note
    build_rootfs
    install_w515_kernel
    make_squashfs_and_initrd
    make_efi_boot_image
    make_iso
    log "v2 草案流程结束；不触碰 /dev/sd*、/mnt/Kylin_2403、/var/backups/w515-golden、/boot/efi。"
}

main "$@"
