# 多分辨率动态适配预研分析（Linux 6.18.68-w515 / Kirin 990 DP）

> 本文件仅为只读预研与补丁草案配套分析，**未修改生产源码树、未编译部署**。
> 对应补丁草案：`patches/multi-resolution-dynamic-timing.patch`
> 证据快照：`evidence/dp_ldi_419.txt`、`evidence/source_snapshots/`、`evidence/dmesg_current_clock.txt`、`evidence/clk_summary_selected.txt`

## 1. 关键结论

1. W515 固件 DT 中实际寄存器块是 **`media1_crgctrl@0xE8601000`**（`compatible = "hisilicon,media1-crg"`），不是主线条目 hi3670.dtsi 的 `0xe87ff000`。`0xe87ff000` 是 Hi3670/HiKey970 主线的 `media1_crgctrl`，在 W515 固件 DT 中不存在。
2. W515 固件 DT 中没有名为 `clk_pxl0` 的时钟。DP/LDI 相关的时钟树实际为：
   - `clk_edc0`（当前运行时 **553,333,334 Hz**）
     - gate：`clk_edc0` @ media1_crg `0xE8601000 + 0x00`，bit 15（`hisilicon,hi3xxx-clkgate = <0x00 0x8000>`）
     - divider：`clk_edc0_div` @ `+0x68`，bits `[5:0]`，`hiword`，分频表 `<max=0x40 min=0x01>`（div = 1..64）
     - gate：`clk_edc0_gt` @ `+0x84`，bit 7
     - mux：`sel_edc0_pll` @ `+0x68`，bits `[9:6]`（mask `0x3c0`）
       - bit 值 2 → `clk_ppll0_media`（门控 `0x410` bit30，PLL 1660 MHz）
       - bit 值 4 → `clk_ppll2_media`（`0x410` bit27，PLL 1920 MHz）
       - bit 值 8 → `clk_ppll3_media`（`0x410` bit28，PLL 1200 MHz）
   - 运行时 `clk_summary`：`sel_edc0_pll = 1660 MHz`，`clk_edc0_div = 553,333,334 Hz`（div=3），`clk_edc0 = 553,333,334 Hz`；`aclk_mmbuf_sw = 1660 MHz`，`aclk_mmbuf_div = 103,750,000 Hz`（div=16），`clk_mmbuf = 103,750,000 Hz`；`clk_dss_axi_mm = 103,750,000 Hz`。
   - `clk_ldi0` 当前为 **19,200,000 Hz**（fixed-factor 1:1，父 `clk_sys_ini` = `clkin_sys` 38.4 MHz / 2），并不是 DP 像素时钟；`clk_ldi1` 当前为 1.29 GHz（另一路 LDI 时钟）。因此后续验证不能把 `clk_ldi0` 当作 DP 像素时钟直接改频率。
3. 当前 6.18 驱动在 DP 路径上明确“保留 UEFI 的 clocks/supplies 不动”（`kirin990_power.c` `kirin990_power_init()`、`kirin_power.c` `kirin_dss_power_on()` 中 `output_dp` 分支）；`pri_rate`/`mmbuf_rate` 仅在 `power_on/power_off` 中使用，**动态模式切换时不会重新 `clk_set_rate`**。
4. 当前 DP LDI 0x11c/0x120 水位硬编码为 1080p 的实测值：
   - `0x11c = 0x12c`（300）
   - `0x120 = 0x109`（265）
   - 来自 4.19 亮屏态现场快照 `dp_ldi_419.txt`（`0xE847E11C=0x12C`, `0xE847E120=0x109`）。
5. `kirin_primary_program()` 仍使用 `k->fw_mode`，而不是当前 CRTC 的 `adjusted_mode`；1280x720 模式切换后仍会按 1920x1080 的 `fw_mode` 计算 primary 层尺寸/裁切，是 Stage26 后 1280x720 黑屏的直接可疑点之一。

## 2. 当前代码问题定位

| 位置 | 问题 | 影响 |
|---|---|---|
| `kirin990_power.c:505` `kirin_primary_program()` | `const struct drm_display_mode *m = &k->fw_mode;` | 模式切换后 primary layer 仍按 UEFI 1080p 尺寸编程 |
| `kirin990_power.c:533-534` `kirin_dp_ldi_program()` | `misc[]` 中写死 `0x11c=0x12c`、`0x120=0x109` | 非 1080p 模式下 LDI FIFO 水位不随分辨率变化 |
| `kirin990_power.c` `kirin_power_init()` / `kirin_dss_power_on()` | DP 分支跳过 clocks/supplies，动态模式不下发 `clk_edc0` 新频率 | 1280x720 等模式只有时序寄存器变化，像素时钟/总线时钟关系未适配 |
| `kirin990_drv.c` `kirin_crtc_atomic_enable/flush` | 仅在 `kirin_pipe_on()`（首次 enable）时调用 `kirin_dss_hw_init()` | 活动 CRTC 上 modeset 时 DP LDI/DSS 未必重新编程；需在 flush/模式变更路径显式处理 |
| `kirin990_power.c` `kirin_init_dbuf()` | DBUF 阈值按 `DBUF_DEPTH=2560` 的固定百分比（90%/80%/70% 等）计算，`FRM_SIZE=hdisplay*vdisplay` 已随模式变化；但 4.19 快照 `0x6e004=0x437=1080-1`，当前驱动把 `hdisplay-1=0x77f` 写到 `DBUF_FRM_HSIZE` | 需进一步核对 `DBUF_FRM_HSIZE` 语义/原厂 `init_dbuf` 反汇编，可能是 720p 黑屏的另一因素 |

## 3. 4.19 参照快照

`<ROOT_MOUNT>/home/w515user/dp_ldi_419.txt`（只读现场快照，已复制到 `evidence/dp_ldi_419.txt`）：

```text
## DP_LDI0 (0xE847E000)
0xE847E000  0x00940058   ; HFP | HBP << 16
0xE847E004  0x0000002B   ; HSW - 1
0xE847E008  0x0000077F   ; HACT - 1 (1920-1)
0xE847E00C  0x00240004   ; VFP | VBP << 16
0xE847E010  0x00000004   ; VSW - 1
0xE847E014  0x00000437   ; VACT - 1 (1080-1)
0xE847E024  0x00000EC1   ; DP_LDI_CTRL enable
...
0xE847E11C  0x0000012C   ; DP_LDI_WM0 = 300 @ 1080p
0xE847E120  0x00000109   ; DP_LDI_WM1 = 265 @ 1080p
...
## DBUF0 (0xE846E000)
0xE846E000  0x001FA400   ; 1920*1080 = 0x1FA400
0xE846E004  0x00000437   ; 1080-1 (注意：当前驱动写 hdisplay-1=0x77F)
```

## 4. 补丁草案内容

`patches/multi-resolution-dynamic-timing.patch` 做了以下保守修改（全部是草案，默认不改变现有 1080p 行为）：

1. `kirin990_dss_regs.h`：增加 `DP_LDI_WM0 (0x11c)`、`DP_LDI_WM1 (0x120)` 命名。
2. `kirin990_drv.h`：增加 `cur_mode` 字段和 `kirin_dss_set_mode()` 原型。
3. `kirin990_power.c`：
   - 新增 `kirin_dp_ldi_watermarks()`：以 1080p 参考值 `0x12c/0x109` 按 `hdisplay` 线性缩放；
   - 新增 `kirin_dp_set_pixel_clock()`：候选将 `clk_edc0` 设为 `max(DSS_CORE_RATE, mode->clock*1000*2)`，但由模块参数 `dp_dynamic_clk`（默认 **false**）控制，避免未验证前改变生产行为；
   - 新增 `kirin_dss_set_mode()`：更新 `cur_mode`，活动 DP 时重新写 DBUF/DP LDI 并使能；
   - `kirin_primary_program()` 改用 `cur_mode`（未设置时回退 `fw_mode`）；
   - `kirin_dss_hw_init()` 开头保存 `cur_mode`；
   - `kirin_dp_ldi_program()` 去掉硬编码 0x11c/0x120，改由水位函数计算写入。
4. `kirin990_drv.c`：
   - `atomic_enable()` 已有 `hw_on` 时调用 `kirin_dss_set_mode()`；
   - `atomic_flush()` 检测 `drm_atomic_crtc_needs_modeset()` 并调用 `kirin_dss_set_mode()`。

## 5. 风险与待验证项（部署前必须）

1. **像素时钟倍率/formula 未最终确认**：当前 1080p UEFI 留下的 `clk_edc0=553,333,334 Hz` 与 148.5 MHz 不是简单整数倍关系；`dp_dynamic_clk` 默认关闭。必须先在允许重启的窗口内用 4.19 原厂 `set_reg_for_dp_ldi`/`dpe_set_clk` 反汇编或 6.18 实机调试验证 `clk_edc0`、`mmbuf` 与 DP LDI 的关系，再决定 `*2`/其他倍率或改用 PLL+divider 计算。
2. **水位公式**：`0x11c/0x120` 在 720p 下的原厂值未知，当前按 hdisplay 比例缩放只是可执行草案；需在 4.19 下切 1280x720 读取 `0xE847E11C/0xE847E120` 校准。
3. **DBUF 寄存器语义**：需确认 `DBUF_FRM_HSIZE` 在原厂 `init_dbuf()` 中是 `hdisplay-1` 还是 `vdisplay-1`；可用 `dp_ldi_419.txt` 的 `0x437` 线索继续反汇编 4.19 `init_dbuf`。
4. 本补丁未处理 4.19 的 `set_reg_for_dp_ldi` 其余字段差异（HANDOVER §2.6 记录 0x30/0x34/0x38/0x3C/0x40/0x80/0x9C 等）；建议连同 720p 现场快照一起复核。
5. 验证顺序：1080p 现状不回退 → `xrandr --output HDMI-1 --mode 1280x720` → 观察 DP_LDI_UNFLOW/underflow 计数、dmesg `clk_edc0` 日志 → 切回 1080p / DPMS off-on。
