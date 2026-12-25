# W515 Proton / Wine 生态可行性勘察（Noon Lab 20261223，只读）

- 时间：2026-12-23 午后
- 主机：Debian 13 (trixie) arm64，内核 `6.18.68-w515 #33`（8 核：4×Cortex-A76 + 4×Cortex-A55），7.6 GiB RAM
- GPU：Mali-G76，Mesa 25.0.7 Panfrost（OpenGL 可用）
- 约束：本阶段仅只读勘察，未安装/卸载任何软件包

## 1. Debian 13 arm64 软件包可用性

| 软件 | 源内候选 | 状态/说明 |
| --- | --- | --- |
| `wine` | `10.0~repack-6`（Architecture: all） | 未安装 |
| `wine64` | `10.0~repack-6` | 未安装 |
| `wine32` | 无候选 | arm64 源未提供 |
| `wine-binfmt` | `10.0~repack-6` | 未安装；需内核 `CONFIG_BINFMT_MISC` |
| `box64` | `0.3.4+dfsg-1`（arm64） | 未安装；用于在 ARM64 Linux 上运行 amd64 Linux 程序 |
| `box64-rk3588` / `box64-rpi4` | 可用 | 针对其他 SoC 的调优包，非 W515 专用 |
| `proton-caller` | `3.1.2-1+b1` | 未安装 |
| `winetricks` | `20250102-1` | 未安装 |
| `steam` | 无候选（仅 `steam-devices`） | 需外部来源，当前未配置 |
| `proton`（Valve） | 无候选 | 需外部来源，未配置 |
| `fex` | 源内为无关的 web 服务包 | 无 FEX-Emu 官方包 |
| `vulkan-tools` | `1.4.304.0+dfsg1-1` | **已安装** |
| `mesa-vulkan-drivers` | `25.0.7-2+deb13u1` | **已安装** |
| `libvulkan1` | `1.4.309.0-1` | **已安装** |

## 2. Vulkan / Panfrost 现状

- `/usr/share/vulkan/icd.d/` 存在 `panfrost_icd.json`，说明 Mesa 构建带 PanVK。
- `vulkaninfo --summary` 实测：
  ```text
  WARNING: panvk is not well-tested on v7, pass
  PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1 if you know what you're doing.
  (VK_ERROR_INCOMPATIBLE_DRIVER)
  GPU0: llvmpipe (LLVM 19.1.7, 128 bits), apiVersion 1.4.305
  ```
- 结论：Mali-G76（GPU v7）的 PanVK 在 Mesa 25.0.7 中默认被拒绝启用（需要实验环境变量
  `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1`，属未充分测试路径），默认 Vulkan 设备是
  **llvmpipe 软件渲染**。OpenGL（Panfrost GL）工作正常，但 Vulkan/DXVK/VKD3D 加速路线
  目前没有可靠硬件后端。

## 3. 内核相关配置

```text
CONFIG_USER_NS=y
CONFIG_FUTEX=y / CONFIG_FUTEX_PI=y / CONFIG_FUTEX_PRIVATE_HASH=y
CONFIG_COMPAT=y
CONFIG_COMPAT_BINFMT_ELF=y
# CONFIG_BINFMT_MISC is not set      <-- wine-binfmt 不可用，需直接调用 wine
CONFIG_DRM_PANFROST=y
CONFIG_DRM_PANTHOR=m
```

- 用户命名空间/futex 支持正常（Proton/Wine 常用）。
- `BINFMT_MISC` 未启用，`wine-binfmt` 的自动执行注册当前不可用，只能显式 `wine xxx.exe` 或配 systemd/脚本。
- 内存 7.6 GiB：中文桌面 + Wine/Proton 与 KVM 虚拟机不宜同时长期运行。

## 4. 可行路线评估（未执行，仅建议）

1. **ARM64 原生 Wine 路线（最可行先试）**
   - 安装 `wine64`/`wine` 10.0（`--no-install-recommends`，约 100~300MB，尚未安装）
   - 先跑简单 Win64 ARM64/文本程序验证基础 Wine + GUI（Xwayland/Wayland）
   - 限制：不能直接替代 x86_64 Windows 软件；`wine32` 无 arm64 包。
2. **Box64 + Wine/Proton 路线（需外部组件）**
   - Debian 源内 `box64 0.3.4` 可运行 amd64 **Linux** 程序；要跑 x86_64 Windows 需要
     外部的 x86_64 Wine/Proton 构建 + Box64/WOW64 配合，Debian 源本身不提供组合包。
   - `proton-caller`、`winetricks` 可用，但 Proton 本体与 Steam 需另取（未配置来源）。
3. **GPU 加速限制**
   - OpenGL/Panfrost 可用，Vulkan 只剩 llvmpipe；DXVK/VKD3D 若走 Vulkan 只能软件执行，
     性能预计很差；可行性需实测但不宜作为近期主路线。
4. **与 Win11 ARM64 VM 分工**
   - Win11 提供完整 Windows 兼容与 x86_64 用户态转译；Proton/Wine 作为轻量补充，
     两者并行归档；当前先完成 Win11 收尾再推进 Wine 小实验更稳妥。

## 5. 结论

- 源内可用的基础组件：`wine64/wine 10.0`、`box64 0.3.4`、`winetricks`、`proton-caller`、`vulkan-tools`。
- 源内**没有** Valve Proton、Steam、FEX-Emu、wine32（arm64）。
- Vulkan 硬件加速当前不可用（PanVK 在 Mali-G76 v7 上默认拒绝，只有 llvmpipe）。
- 建议后续（需另行确认安装）：先安装 `wine64` 做最小 Win64 测试，再决定是否引入 Box64 外部构建；不建议现在安装 Proton/Steam。
