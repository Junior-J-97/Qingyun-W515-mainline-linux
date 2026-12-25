# W515 Hardware Enablement Project Overview (Sanitized)

This project adapts Debian 13 (Trixie) arm64 with KDE Plasma Wayland to the
Huawei Qingyun W515 / Kirin 990 platform. Self-authored work includes:

- Kirin 990 display subsystem (DSS/DP/DSI) kernel port and staged bring-up patches;
- device-tree fixups for USB, display, storage, and PCIe topology;
- 6.18 LTS kernel configuration and incremental patch series through Stage 29 rc2;
- KDE Plasma 6.3 Wayland stabilization, including KWin Overview hot-corner
  mitigation (`BorderActivate=9`) and fcitx5-only session environment;
- Renesas uPD720202 USB xHCI runtime-PM stabilization and a watchdog service for
  RTL8153 USB Ethernet recovery;
- QEMU/KVM ITS 4KB research patches and virtualization notes.

Stage 29 rc2 deliberately keeps the UEFI `simple-framebuffer` alive on the DP
path, makes DFC/DSS diagnostics read-only, preserves RCH3 diagnostic logging,
and retains multi-resolution dynamic timing support. The kernel release string
must be exactly `6.18.68-w515` so existing modules (notably `xhci_pci_renesas`
and `r8152`) load correctly.

This overview intentionally omits private hostnames, addresses, credentials and
internal documentation.
