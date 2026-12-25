# W515 RCH3 双缓冲失败与间歇性 RGB 偏色根因分析（Stage 29）

- 日期：2026-12-23 晚
- 工作目录：`<WORKSPACE>/display_lab_20261223/`
- 内核基线：`6.18.68-w515 #33`（工作槽 `7900c80c...`；golden `7a99c17c...`）
- 隔离源码树：`display_lab_20261223/src_tree/linux-6.18.68`（git 分支 `stage29-display-fix`）

## 一、当前正常 RGB 现场（baseline_normal_rgb_snapshot.txt）

```text
card1-Unknown-1 connected disabled（simpledrm simple-framebuffer，1920x1080）
card2-HDMI-A-1  connected enabled  enabled（kirin990-dss，1920x1080@60）
/sys/kernel/debug/dri/2/kirin_state:
  power on (UEFI pipeline), power-ups 0, eDP link failures 0
  rch 2 layer 0 underflows 0 vblanks ...
  blits ... src ... px 0xff26536d -> dst 0xff26536d dram 0xff26536d
  dma addr 78e00000 stride 7680 ctrl 0x30 ch_ctl 0xf001 oft 0,0-479,1079
  dfc size 0x77f0437 fmt 0xa clip 0x0/0x1
  mctl sel 0xffffff2e oen 0x102 mutex 0x0 flush_status 0x1fffff status 0x4
  dp ldi ints 0x1c080 msk 0x1ffeb, dbuf 0 ch 0 flips 0
```

关键观察：
- 正常输出通道为 `RCH2`（UEFI 初始通道），`DMA_CTRL=0x30` → `DMA_CTRL_FMT(6)` = `DMA_FMT_XRGB8888`；
- `DFC_DISP_FMT=0xa` → `(0xa >> 1) = 5` = `DFC_FMT_XRGB8888`；
- 当前扫描格式为 `(DMA_FMT=6, DFC_FMT=5)`，即 Stage27 表里的 `(6,5)` 组合；
- 当前 KDE/KWin 主 plane 使用 `AR24 (DRM_FORMAT_ARGB8888)` framebuffer（`/sys/kernel/debug/dri/2/state`），
  `kirin_dp_blit()` 原始拷贝 4 字节像素到 pinned scan_dma（`0x78e00000`），
  硬件按固定 `(6,5)` 扫描，颜色正常；
- `Unknown-1` 仍作为 card1 存在（当前 disabled，仅因 KDE kscreen 配置关闭）。

## 二、RCH3 double buffer setup failed 根因

### 2.1 代码路径

`drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c: kirin_dp_dbuf_setup()`（在
`kirin_takeover()` 中调用：`kirin_dp_scan_setup()` 之后）：

- 固定 `ch = KIRIN_DP_RCH = 3`（G0 通道，`kirin_rch[3] = { 0x38000, smr_first=9, smr_num=4 }`）；
- `k->ch` 保持 UEFI 固件扫描通道 `RCH2`（`kirin_find_fw_layer()` 读回）；
- 尝试初始化 RCH3：
  1. 写 `DSS_GLB + GLB_MODULE_CLK_SEL`、`DSS_DISP_GLB + MODULE_CORE_CLK_SEL`、
     `DMA_CH_CLK_SEL=0`、`DMA_FBCD_CTRL_GATE=0xc`；
  2. 写 SMMU SMR bypass、DMA OFT/MASK/STRETCH、DMA_CTRL、DMA_DATA_ADDR0、
     DMA_STRIDE0、DMA_BUF_CTRL、DMA_CH_CTL | CH_CTL_EN、DFC 全套寄存器；
  3. 写 `MCTL_RCH_STARTY(ch)`、`MCTL_RCH_OV_OEN(ch)`、`MCTL_RCH_FLUSH_EN(ch)`；
  4. 读回校验 `rd_addr == dma`、`rd_ctl & CH_CTL_EN`、`rd_oen == oen`、
     `OV0_SEL nibble`。

### 2.2 实测失败读数

每次启动固定出现：

```text
DP: RCH3 double buffer setup failed
 (0x0/0x78e00000 ctl 0xf000 oen 0x102/0x102 sel 0xffffff2e/0xffffff2e clk 0x0/0xc),
 using single buffer
```

解读：
- 写 `DMA_DATA_ADDR0 = 0x78e00000`，读回 `0x0`；
- 写 `DMA_CH_CTL = k->rch_ctl | CH_CTL_EN = 0xf001`，读回 `0xf000`：
  **bit0 `CH_CTL_EN` 未保持，地址寄存器未保持**；
- `MCTL_RCH_OV_OEN` / `OV0_SEL` 读回一致（OEN 可写/保持）；
- `DMA_CH_CLK_SEL` 读回 0，`DMA_FBCD_CTRL_GATE` 读回 0xc（说明该寄存器写可读回）。

### 2.3 根因结论

1. UEFI 接管态只使能了固件扫描通道 `RCH2` 对应的 MIF 通道
   （boot 快照：`MIF_CH2 (0x0a060) CTRL0=1`，`MIF_CH3 (0x0a080) CTRL0=0`）；
2. RCH3 的 DMA 寄存器块不在当前 UEFI 接管态的有效/使能通道集合内：
   - DMA 地址与 CH_CTL.EN 写入被硬件忽略（读回 0 / 0xf000）；
   - 这与寄存器地址/偏移无关（同一 `r->dma=0x38000` 布局下 `DFC_DISP_FMT` 等可读回，
     `MCTL_SYS` 的 OEN/SEL 也可保持），说明 RCH3 DMA 通道处于未使能/未纳入
     当前接管管线状态（可能受 MIF 通道使能、安全态/通道归属与时钟门控约束）；
3. 历史实验（2026-12-17，#91 镜像）曾尝试在 `kirin_dp_dbuf_setup()` 追加
   `MIF_CH(ch)+MIF_CTRL0 BIT(0)` 与 `MIF_CMD_RELOAD`，结果：
   - RCH3 仍然 `DMA_DATA_ADDR0` 读回 0、`CH_CTL` bit0 不保持；
   - 并在启动接管后触发 1 次 `DP LDI underflow`（`underflows 1`），出现黑屏，
     最终回滚到 #90 基线（见 HANDOVER §2.6.79）；
4. 因此**不能盲猜 RCH3/MIF 的未知硬件位强制打开**。RCH3 双缓冲在当前
   UEFI 接管模型下不可安全启用；当前稳定方案保持单缓冲 vblank 同步 blit
   （`dbuf 0 ch 0 flips 0`，`blits ~60Hz`，`underflows 0`）。

### 2.4 本次 Patch 02 处理

- 不盲猜硬件位，不强行启用 RCH3；
- 在 `0002-drm-kirin990-diagnose-rch3-double-buffer-setup.patch` 中扩展失败诊断，
  打印：`MIF_ENABLE`、`MIF_CH(k->ch)+CTRL0`、`MIF_CH(ch)+CTRL0/CTRL1`、
  `MIF_CMD_RELOAD`、`GLB_MODULE_CLK_SEL`、`MODULE_CORE_CLK_SEL`、
  `DMA_CH_CLK_SEL`、`DMA_FBCD_CTRL_GATE`、`DMA_CTRL`、`DFC_DISP_FMT`；
  供后续独立 branch 在明确安全态/MIF 通道归属后继续研究 RCH3 双缓冲。
- 行为保持与当前一致（失败自动回退单缓冲），降低风险。

## 三、间歇性 RGB 偏色根因（Patch 03 依据）

### 3.1 现场证据与现象

- 2026-12-23 上午 10:5x、晚 22:xx 各出现一次 KDE 物理屏 RGB/颜色异常；
- KDE 截图颜色正常（合成器 framebuffer 像素正确），NightColor 未启用、
  ICC none、colord 无自定义 ICC、内核无 DRM/Panfrost 报错；
- UI 重启后颜色恢复正常；说明问题在 DSS/DFC/DP 输出格式状态，
  且与 UEFI 接管状态及会话/合成器重新配置有关。

### 3.2 代码层原因

1. **接管路径首次只写一次 DFC**
   - `kirin_takeover()` → `kirin_dp_scan_setup(k, fmt=DRM_FORMAT_XRGB8888)`
     使用 `dss_rmw()` 修改 `DFC_DISP_FMT` 的 `GENMASK(5,1)`，之后 RCH2
     进入 Route A 固定扫描缓冲（`DMA_DATA_ADDR0` 只在接管时 latch）；
   - `kirin_plane_atomic_update()` 在 DP 路径只做 `pinned_fb` + blit，
     **不会在每次使能/格式变化时重新写 DFC**；
2. **DPMS/模式/会话切换后 DFC 状态没有显式刷新**
   - `kirin_crtc_atomic_enable()` 在 DP 路径可能因 `hw_on` 保持 true 而
     跳过 `kirin_pipe_on()`，也不会重写 DFC；
   - `kirin_dfc_write_fmt` 不存在：原 `dss_rmw` 是“读旧值改字段再写”，
     若 UEFI/上次会话遗留的 DFC 状态或读写时序异常，缺少写入后读回校验与重试；
3. **simpledrm/Unknown-1 双 DRM 设备并存**加剧状态不一致：
   `simple-framebuffer` 一直保留（原代码在 DP 路径明确打印
   `DP: keeping simpledrm alive` 并跳过 aperture removal），
   GNOME/KDE 在双输出与单输出之间切换时更易触发 plane/格式重配置差异。

### 3.3 本次 Patch 03 修复

`0003-drm-kirin990-force-reprogram-dfc-format-on-enable.patch`：

1. 新增 `kirin_dfc_write_fmt()`：
   - 读取当前 `DFC_DISP_FMT`，清除 `GENMASK(5,1)` 并写入期望 `dfc_fmt << 1`；
   - 写入后读回校验，不匹配自动重试一次；仍不匹配打印 `drm_warn`（含 want/got/old）；
   - 所有 DFC 写入路径统一使用该 helper：
     `kirin_rch_update()`、`kirin_layer_program()`、`kirin_dp_scan_setup()`、
     `kirin_dp_dbuf_setup()`；
2. `kirin_dp_scan_setup()` 记录 `scan_dfc_fmt`/`scan_dfc_valid`，并在
   `drm_info` 中输出当前 DFC 格式；
3. 新增 `kirin_dp_dfc_force_reprogram()`：
   - 在 `kirin_crtc_atomic_enable()` 中（DP 管线，含 DPMS 唤醒/首次 enable）
     加 MCTL mutex 后强制再写一次当前 `scan_dfc_fmt` 并打印
     `DP: forced DFC format refresh on RCHn (dfc_fmt=...)`；
4. `kirin_plane_atomic_update()`（DP 路径）：
   - 记录 `pinned_fourcc`；当主 framebuffer 格式发生变化（`was_pinned`）时，
     打印 `DP: primary fb format now ..., forcing DFC refresh` 并强制刷新 DFC 格式；
   - **不改变正常扫描格式选择**（仍保持 `(DMA_FMT=6, DFC_FMT=5)`，与当前正常
     RGB 现场 `dfc fmt 0xa` 一致），只做显式重写 + 读回校验，避免引入颜色映射回归。

### 3.4 同时 Patch 01：清理 simple-framebuffer

- 原驱动在 DP 分支刻意保留 simpledrm（`keeping simpledrm alive`）；
- Patch 01 移除此特例：在 `drm_dev_register()` 前对所有路径调用
  `aperture_remove_all_conflicting_devices(kirin_drm_driver.name)`（内核 6.18 的
  libvirt/DRM aperture helper 实际 API 为 `<linux/aperture.h>` 的
  `aperture_remove_all_conflicting_devices()`，等价于任务书中的 aperture removal），
  成功打印 `aperture: removed conflicting framebuffer devices
  (simpledrm/simple-framebuffer)`；失败返回错误。
- 预期效果：加载 Stage29 内核后 `card1/simpledrm` 被注销，系统只保留
  `card2/HDMI-A-1`，不再产生 `Unknown-1`。

## 四、补丁清单

```text
patches/
├── 0001-drm-kirin990-remove-simple-framebuffer-aperture.patch
├── 0002-drm-kirin990-diagnose-rch3-double-buffer-setup.patch
├── 0003-drm-kirin990-force-reprogram-dfc-format-on-enable.patch
└── 0004-drm-kirin990-multi-resolution-dynamic-timing.patch
    （含 m->vrefresh -> drm_mode_vrefresh(m) 适配 + kirin990_dp.c 包含
      kirin990_drv.h 修复 kirin990_dp_bind missing-prototype 警告）
```

## 五、后续验证建议（未部署，仅隔离构建）

1. Stage29 候选 Image 仅保存在 `display_lab_20261223/Image-6.18.68-w515-stage29-rc1`，
   未写 `/boot/efi/w515`；需要维护窗口人工确认后再考虑部署；
2. 部署验证重点：`Unknown-1` 是否消失、启动/DPMS/会话切换后 KDE RGB 是否稳定、
   `RCH3 diag` 日志中 MIF/时钟寄存器数值、`kirin_state` 中 DFC 格式 `0xa` 是否保持；
3. 多分辨率动态时钟补丁默认 `dp_dynamic_clk=false`（保持 opt-in），仍需实机校准 720p。
