# W515 Overnight Lab 20261223 — 晨间报告

- 日期：2026-12-23（安装时段 03:42:22 ~ 03:50:23 CST）
- 工作目录：`<WORKSPACE>/overnight_lab_20261223/`
- 实际执行范围：**仅 GNOME 48 安装（仅安装，不切会话、不做嵌套冒烟、不重启 SDDM、不触碰 Win11）**
- 明确未执行：P2 脱敏（等驱动验收）、P3 ISO 勘察、P4 遗留补丁隔离编译、P5 Proton/Wine 勘察

## 1. GNOME 安装结果（P_G）

| 项目 | 结果 |
| --- | --- |
| 命令 | `sudo systemd-inhibit ... apt-get install -y --no-install-recommends gnome-core` |
| 退出码 | `install_rc=0` |
| 变更 | 新装 267 个，升级 2 个，卸载 0 个 |
| 体积 | 下载 201 MB，解压额外 752 MB |
| 根分区 | `/dev/sde5` 30G，已用 18G（62%），可用 11G |
| 关键包 | `gnome-core 1:48+2`、`gnome-shell 48.7-0+deb13u2`、`gnome-session 48.0-1+deb13u1`、`libmutter-16-0/mutter-common 48.7-0+deb13u1`、`gdm3 48.0-2` |
| Shell 版本 | `GNOME Shell 48.7` |
| 会话文件 | `/usr/share/wayland-sessions/gnome.desktop`、`gnome-wayland.desktop` 已出现 |

## 2. SDDM / 显示管理器复核

- `/etc/systemd/system/display-manager.service -> /usr/lib/systemd/system/sddm.service`
- `/etc/X11/default-display-manager` = `/usr/bin/sddm`
- `sddm`：`active`；`gdm3`：`inactive`
- `/etc/sddm.conf.d/10-autologin.conf` 未修改（仍为 `User=w515user` / `Session=plasma`）
- 预置 debconf：`shared/default-x-display-manager=sddm`、`gdm3 daemon_restart=false`、`start-on-install=false`
- 安装过程中 gdm3 postinst 出现 `gdm.service is not active, cannot reload`（预期，未启用），无影响

## 3. 红线复核

```text
7a99c17c12de0bafb45f4f0725dab165ceb07e906a320b0c01ae6a383e3d3d13  /var/backups/w515-golden/Image-6.18.68-w515-native-dss-final.golden
476e302f93a401d5a4de5f2d248dbd1917c0462b03500d64c2dfe1fe842e6d10  <LIBVIRT_IMAGES>/win10-ltsc-arm64.clean-base.qcow2
```

- `/sys/block/sdc/ro=1`（只读未变）
- `win10-ltsc-arm64`：关闭；`win11-arm64`：关闭（未触碰）
- 未写 `/boot/efi`、`/boot/w515`、grub、`/mnt/Kylin_2403`、任何 `*.golden`、Win10 镜像
- 未重启/关机主机；`/etc/sddm.conf.d` 未改

## 4. 产物与备份

```text
overnight_lab_20261223/
├── OVERNIGHT_PLAN.md
├── MORNING_REPORT.md
└── gnome/
    ├── gnome_install.sh
    ├── install.log                 # 完整安装日志（含 DONE install_rc=0）
    └── backup/
        ├── sddm.conf.d/
        ├── default-display-manager.txt
        ├── display-manager.service.txt
        ├── dpkg-selections.before.txt
        ├── apt-manual.before.txt
        ├── sddm-active.before.txt
        ├── golden.sha256
        ├── clean-base.sha256
        └── df-before.txt
```

- 本地 HANDOVER：`<WORKSPACE>\HANDOVER.md`（已追加 §37）
- 本地备份：`HANDOVER.md.bak-pre-gnome48-install-20261223`
- 远端备份：`<LIBVIRT_IMAGES>/HANDOVER.md.bak-pre-gnome48-install-20261223`

## 5. 晨间验证建议（需在场）

1. 通过 SSH 恢复保障已就绪（显示管理器仍为 SDDM，不会自动进 GNOME）。
2. 测试 GNOME：退出当前 Plasma 会话或在 SDDM 选择 `GNOME` / `GNOME on Wayland` 登录；
   若黑屏/异常，SSH 恢复：确保 `display-manager.service -> sddm.service`、`/etc/X11/default-display-manager=/usr/bin/sddm`、`Session=plasma`，再 `systemctl restart sddm`。
3. 如需回滚安装：卸载 `gnome-core`/`gdm3` 等包属高危操作，另行确认后执行。

## 6. 收尾

按用户指示：确认 VM 均关闭 → W515 `systemctl poweroff` → 本机 Windows 定时关机。
