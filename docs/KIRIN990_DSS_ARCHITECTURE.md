# Kirin 990 DSS Architecture and OEM 4.19 Register Reference
# Kirin 990 DSS 架构与 OEM 4.19 寄存器参考

> Sanitized public reference derived from local W515 engineering evidence snapshots.
> No vendor binaries, firmware or private host details are included.

- 生成时间：2026-12-25（W515 Overnight Lab）
- 目标：为 DSS 五个长期难题中的 **#2 零拷贝直扫、#3 RCH3 双缓冲时钟门控、#4 独立冷启与动态分辨率、#5 s2idle 唤醒恢复** 建立可审计的寄存器/流程真值表。
- 证据边界：本文**只读取**下列本地归档证据与当前 Stage30-RC5 (`49f255cb5`) 源码注释，**未访问 `/dev/sdc`、`/dev/sdd*`、`/mnt/Kylin_2403`**；临时分析目录以外无写操作。
- 证据来源：
  - `reference-snapshots/dp_ldi_419.txt`：4.19 亮屏态寄存器快照（DP_LDI0 / DPTX / MIF / MCTL / DBUF 等）。
  - `reference-snapshots/dmesg_current_clock.txt`：UEFI 接管态 KDUMP 与当前驱动早期日志（RCH2/RCH3、GLB_CLK、DISPLAY_GLB、MIF、DBUF、DP_LDI0）。
  - `reference-snapshots/clk_summary_selected.txt`：当前运行时时钟树速率。
  - `reference-snapshots/source_snapshots/`：`kirin990_dss_regs.h`、`kirin990_drv.h`、`kirin990_power.c`、`kirin990_drv.c`、`60-graphics.dtsi` 等源码快照。
  - 当前 Stage30-RC5 源码：`Linux 6.18.68 W515 tree/drivers/gpu/drm/hisilicon/kirin990/`。
  - 历史静态逆向文字归档：`internal engineering notes` §2.6.74（原厂 4.19 `vmlinuz` 只读反汇编结论，未在本轮重新读取 `/dev/sdc`）。
- 标记约定：
  - **[实测]**：来自证据快照或已完成的 W515 实机启动日志，可直接作为事实使用。
  - **[源码]**：当前/归档源码注释与常量明确给出的值。
  - **[已知分析]**：历史 4.19 静态逆向文字归档结论，本轮未重新验证二进制。
  - **[缺失]**：证据快照中不存在对应反汇编/寄存器真值，必须在后续离线逆向中补齐，**禁止猜测写入**。

---

## 0. 快速索引：DSS 地址空间与关键寄存器

DSS 基址：`0xe8400000`（`kirin990_dss_regs.h`）。

| 模块/寄存器 | 偏移（相对 DSS base） | 说明 | 证据 |
| --- | --- | --- | --- |
| `DSS_GLB` | `0x12000` | GLB 控制/时钟/中断 | [源码] |
| `GLB_MODULE_CLK_SEL` | `DSS_GLB + 0x300 = 0x12300` | 模块时钟选择/门控值，UEFI 快照 `0x01800000` | [实测] dmesg `12300=01800000`；[源码] `kirin_clk_gating[]` 写同值 |
| `DSS_GLB + 0x304` | `0x12304` | 快照 `0xffffffff`，功能未在快照中注释 | [实测] |
| `DSS_DISP_GLB` | `0xa1000` | 显示 GLB/DPP/IFBC 开关 | [源码] |
| `MODULE_CORE_CLK_SEL` | `DSS_DISP_GLB + 0x034 = 0xa1034` | 核心时钟选择，快照 `0x00030000` | [实测] dmesg `a1034=00030000`；[源码] `kirin_clk_gating[]` 写同值 |
| `DSS_MCTL_SYS` | `0x10000` | MCTL 系统/通道仲裁/刷新 | [源码] |
| `MCTL_RCH_FLUSH_EN(ch)` | `0x100 + 4*ch`（RCH2=`0x10108`，RCH3=`0x1010c`） | 单通道刷新使能（每通道独立地址） | [源码] `kirin990_dss_regs.h`、`kirin_dp_scan_setup()` |
| `MCTL_OV0_FLUSH_EN` | `0x128` | OVL0 刷新使能（值为 `0xd`） | [源码] |
| `MCTL_RCH_OV_OEN(ch)` | `0x160 + 4*ch` | 通道→OVL 输出使能（OV0=bit8, OV1=bit9） | [源码] 快照 `10168=00000102`（ch2 OEN=0x102=OV0|OV1） |
| `MCTL_RCH_OV0_SEL` | `0x180` | OVL0 各层读通道 nibble（layer0 为 bits[7:4]），UEFI 快照 `0xffffff2e` → layer0=ch2 | [实测] dmesg `10180=ffffff2e`；[源码] `kirin_dp_dbuf_flip()` |
| `MCTL_RCH_STARTY(ch)` | `0x1c0 + 4*ch` | 起始行，快照 ch2 `0x00080000`（`101c0`） | [实测]；[源码] |
| `DSS_MCTL_CTL0` / `CTL1` | `0x10800` / `0x10900` | MCTL 实例；UEFI 用 CTL0/OVL0/RCH2，4.19 亮屏态用 CTL1/OVL1/RCH3 | [实测]+[已知分析] |
| `MCTL_CTL_MUTEX` | `0x004` | MCTL 总 mutex（写 1 持锁，写 0 提交） | [源码] |
| `MCTL_CTL_MUTEX_RCH(ch)` | `0x030 + 4*ch`（CTL0: ch2=`0x10838`，ch3=`0x1083c`） | 每读通道独立 mutex | [源码]；快照 `10838=1`、ch3 未见保持 |
| `DSS_OVL0` / `OVL1` | `0x60000` / `0x60400` | 叠加层；UEFI OVL0、4.19 OVL1 | [源码] |
| `DSS_SMMU` | `0x80000` | DSS 内部 SMMU；`SMMU_SCR` 快照 `0x000f8001`（全局 bypass） | [实测]；[源码] |
| `DSS_MIF` | `0xa000` | MIF/MMU 接口；`MIF_CH(ch)=0x20*(ch+1)`；`MIF_ENABLE=0x000`；`MIF_CMD_RELOAD=0x0a00` | [源码] |
| `DSS_DBUF0` | `0x6e000` | DBUF 阈值/水位 | [源码]；[实测] |
| `DSS_DP_LDI0` | `0x7e000` | DP 专用 LDI（W515 实际输出口；DSI0 内嵌 LDI 在 `0x11b8` 恒为 0） | [实测]+[已知分析] |
| `DSS_DP_LDI0 + 0x248/0x24c` | `0x7e248`/`0x7e24c` | DP LDI 中断状态/掩码；UEFI 快照 `0x1c000/0x1ffeb` 附近，4.19 快照 `0x1c000/0x1fe69` | [实测] |
| `DSS_PIPE_SW_DP` | `0xbe080` | DP 管线开关（`+0x10/+0x14/+0x18/+0x1c`） | [源码]；4.19 快照 `be090=2/094=1/098=2/09c=1` |
| `DPTX core` | `0xf8500000` | Synopsys DPTX；4.19 亮屏态见下 | [实测] `dp_ldi_419.txt` |

### 0.1 读通道基址表（当前源码 `kirin_rch[]`）

| 逻辑通道 | 通道号 | DMA 块偏移 | SMMU SMR 起始/数量 | 备注 |
| --- | ---: | ---: | ---: | --- |
| VG0（RCH2） | 2 | `0x20000` | 5 / 4 | **UEFI 实际扫描通道**；当前 pinned scanout 使用 |
| G0（RCH3） | 3 | `0x38000` | 9 / 4 | 4.19 实际 DP 通道；当前双缓冲尝试失败通道 |
| VG1（RCH4） | 4 | `0x28000` | 13 / 4 | 未用 |
| G1（RCH5） | 5 | `0x40000` | 17 / 4 | 未用 |
| 其他 | 0,1,6,7 | `0x52000,0x53000,0x50000,0x51000` | — | 光标/其他用途 |

通道内通用 DMA/DFC 偏移（相对通道 DMA 基址，来源于 `kirin990_dss_regs.h`）：

| 寄存器 | 偏移 | 快照/UEFI 值（RCH2，`0x20000` 基） |
| --- | ---: | --- |
| `DMA_OFT_X0/Y0/X1/Y1` | `0x000/0x004/0x008/0x00c` | `20008=0x1df`、`2000c=0x437`（1080p：X1=479? Oft 为右边界/行数相关） |
| `DMA_STRETCH_SIZE_VRT` | `0x018` | `20018=0x437` |
| `DMA_CTRL` | `0x01c` | `2001c=0x28`（早期）→ `0x30`（RC4 后） |
| `DMA_DATA_ADDR0` | `0x060` | UEFI 原 `0x63807000`；当前 pinned `0x78600000`/`0x78e00000` |
| `DMA_STRIDE0` | `0x064` | `0x000001e0`（1920×4/16 = 480）；RC4 后 `stride 7680` 为 `0x1e00`? 见注意 |
| `DMA_CH_CTL` | `0x0d4` | `200d4=0x0000f001`（bit0=CH_CTL_EN） |
| `DMA_CH_CLK_SEL` | `0x0e0` | RCH2 可用；RCH3 读回 `0x0` |
| `DMA_FBCD_CTRL_GATE` | `0x98c` | RCH3 读回 `0xc` |
| `DFC_BASE + DFC_DISP_SIZE` | `0x100` | `20100=0x077f0437`（width-1=0x77f, height-1=0x437） |
| `DFC_BASE + DFC_DISP_FMT` | `0x10c`（`DFC_BASE=0x100` + `0x0c`） | UEFI 初次 `0xc`，二次接管后 `0xa`；4.19 快照 `2010c=0x0000000c` |
| `DMA_BUF_CTRL` | `0x800`（`DMA_BUF_BASE + 0x000`） | RCH2 快照 `20800=0xc` |
| `CH_REG_DEFAULT` | `0xa00` | 通道默认寄存器区 |

> 注意：`DMA_STRIDE0` 在源码中按 16 字节单位写入：`1920*4/16 = 480 (0x1e0)`（快照 `20064=0x1e0`）；驱动状态日志中的 `stride 7680` 是 `DMA_STRIDE0 * 16` 的字节步长换算。不同日志/快照单位不可直接混写。

### 0.2 4.19 亮屏态寄存器快照真值（`dp_ldi_419.txt`）

```text
DP_LDI0 (0xE847E000, base DSS+0x7e000):
  +000 = 0x00940058   ; HFP=0x58(88) | HBP=0x94(148) << 16
  +004 = 0x0000002B   ; HSW-1 = 43 (HSW=44)
  +008 = 0x0000077F   ; HACT-1 = 1919 (1920)
  +00C = 0x00240004   ; VFP=4 | VBP=0x24(36) << 16
  +010 = 0x00000004   ; VSW-1 = 4 (VSW=5)
  +014 = 0x00000437   ; VACT-1 = 1079 (1080)
  +024 = 0x00000EC1   ; DP_LDI_CTRL enable
  +050 = 0x00000004   ; VFP
  +11C = 0x0000012C   ; 4.19 watermark 300
  +120 = 0x00000109   ; 4.19 watermark 265
DPTX (0xF8500000):
  +200 = 0x00000012   ; CCTL
  +300 = 0x00210020   ; VSAMPLE (DUAL_PIXEL)
  +30C = 0x00000003
  +310 = 0x07800460
  +314 = 0x002D0438
  +318 = 0x002C0058
  +31C = 0x00050004
  +320 = 0x0004079A
  +A00 = 0x00000360   ; PHYIF (2 lanes, HBR2)
MIF:
  0x0a000 = 0x00000001 (MIF_ENABLE)
  0x0a060 = 0x00000001 (MIF_CH2 CTRL0 使能)
  0x0a080 未显示使能（MIF_CH3 未使能）
MCTL/OVL:
  MCTL_CTL1 0x10950=8, 0x10960/64=0x3ff, 0x10978=0xffffbfff, 0x109e0=0x00b03a20
  OVL1 0x60400 起始；PIPE_SW_DP 0xbe090..09c = 2/1/2/1
DBUF0:
  0x6e000 = 0x001FA400 ; 1920*1080
  0x6e004 = 0x00000437 ; 1080-1（与当前驱动写 hdisplay-1=0x77f 语义不同，需核对）
```

UEFI 接管态（`dmesg_current_clock.txt` 两次启动快照）关键值：

```text
DSS core clock 553333334 Hz, mmbuf 208000000 Hz
12300=01800000 12304=ffffffff
a1034=00030000 a1038=ffffffff
7e000..7e020 时序与 4.19 一致（00940058/2b/77f/00240004/4/437），7e024=0xec1
7e11c=00000187 7e120=000001e7（第一次快照）；第二次 7e11c=000003a2 7e120=000002a4
RCH2: 20060=63807000 (UEFI fb), 20064=1e0, 200d4=f001, 2010c=0c, 20800=0c
RCH3 尝试：DMA_DATA_ADDR0 读回 0、CH_CTL 0xf000（bit0 未保持）、CH_CLK=0x0、FBCD_GATE=0xc
```

---

## 1. 零拷贝地址更新（难题 #2）

### 1.1 已确认事实

1. **实际扫描通道**：W515 UEFI 管线为 `RCH2(0x20000) → OVL0(0x60000) → MCTL_CTL0(0x10800) → PIPE_SW_DP(0xbe080) → DP_LDI0(0x7e000) → DPTX(0xf8500000)`。[实测]
2. **帧缓冲物理地址寄存器**：RCH 通道 `DMA_DATA_ADDR0 = 通道 DMA 基址 + 0x060`（RCH2: `0x20060`；RCH3: `0x38060`）。快照中 `0x20060=0x63807000` 即 UEFI 原始扫描地址；当前驱动把新分配的 pinned 物理地址写为 `0x78e00000`（RC4/RC5 已稳定锁存）。[实测]
3. **单通道刷新位**：`MCTL_SYS + 0x100 + 4*ch`（`MCTL_RCH_FLUSH_EN(ch)`），RCH2 为 `0x10108`、RCH3 为 `0x1010c`；必须在 `k->mctl + MCTL_CTL_MUTEX`（CTL0 时 `0x10804`）持锁期间写入地址/步长并置该通道 flush，再释放 mutex。[源码]+[实测]
4. **RC3 反证**：移除 `MCTL_RCH_FLUSH_EN` 后 `kirin_state.dma addr` 仍是 UEFI 旧值 `0x63807000`（RC3 #38 实测），恢复 RC4 原版 `MCTL_RCH_FLUSH_EN(k->ch)` 后恢复 `0x78e00000`、`ctrl 0x30`、`underflows 0`。故该 per-channel flush 是地址从影子寄存器锁存到扫描硬件的**必要**条件之一。[实测]
5. **全局刷新是危险操作**：历史试验中写 `DSS_MIF + MIF_CMD_RELOAD`（`MIF_CMD_RELOAD=0x0a00`，另有 `AIF_CMD_RELOAD=0x0a00`）/全通道刷新的尝试曾导致 DP LDI underflow/黑屏；Stage30-RC1 触碰 `MIF_CMD_RELOAD` 也造成状态丢失。任何零拷贝实现必须只操作 RCH2 单通道 [ch=2] 的寄存器，**禁止**写 `MIF_CMD_RELOAD` / 全通道 `FLUSH_EN` / `MCTL_OV0_FLUSH_EN` 以外未知位。[实测]+[源码注释]
6. **单帧地址更新未闭环**：历史实验（§2.6.43 D）显示：接管后第一次把 `0x63807000→0x78600000` 生效；之后向 `DMA_DATA_ADDR0` 写任何值（含 0x63807000、0x40000000、0x78601000、0x30000000，甚至停 `CH_CTL`、重写、再使能、写 `0x7e048` 单帧触发）回读仍为旧值，**不 latch**。因此“每帧零拷贝切换源物理地址”目前仍缺 4.19 `rch_setup` / `mif_config` 的精确阴影锁存/加载位定义。[实测]

### 1.2 安全单通道更新候选序列（仅实验方案，当前未启用）

在 vblank 消隐期内，保持 UEFI 管线其余状态不变：

```text
1) 读取并校验 RCH2 基本配置：2001c/20064/200d4/20100/2010c/20800
2) 获取 CTL0 mutex：0x10804 = 0x1（MCTL_CTL_MUTEX）
3) （可选）0x10838 = 0x1（MCTL_CTL_MUTEX_RCH(2)）
4) 写 RCH2 DMA_DATA_ADDR0 (0x20060) = new_fb_phys_addr
5) 写 RCH2 DMA_STRIDE0 (0x20064) = pitch/16（如 1920x4/16 = 0x1e0）
6) 写 MCTL_RCH_FLUSH_EN(2) (0x10108) = 0x1（仅 RCH2！）
7) 释放 CTL0 mutex：0x10804 = 0x0（必要时释放 MUTEX_RCH(2)）
8) 回读 0x20060/0x20064/0x200d4/0x2010c；若不等于写入值，立即放弃本帧并保持 pinned 78e00000 软件 blit 回退
```

未验证/禁止项：
- 写 `0x10128`（`MCTL_OV0_FLUSH_EN`）虽然当前 RC4 scan_setup 写 `1`，但是否适用于每帧动态切换尚无证据；先保持只为 RC4 已验收的 takeover 序列使用，不扩展到每帧。[缺失]
- **不要**在动态切换路径改 `DFC_DISP_FMT`；当前颜色策略是只读 DFC 并用软件 R/B swap 修正（Stage30-RC5）。若真零拷贝直扫需锁定 DFC 格式为 `0xa`，须另行验证。[缺失]
- 如果每帧更新失败，根因可能是 RCH2 影子寄存器只在特定 reload/latch 条件下生效；必须先从离线 4.19 反汇编提取 `rch_setup` / `mif_config` 的完整指令与位掩码，再做写操作。[缺失]
- 当前验证证据中 `MCTL_SYS` 的 4.19 快照 `0xE8410200..0xE8410250` 多数为 `0x00020000`（`FLUSH_EN` 区域）；该位含义未解码，不能据此猜测寄存器写值。[缺失]

### 1.3 待补齐清单（#2）

- [缺失] 4.19 `rch_setup` / `mif_config` 函数的精确反汇编（本证据目录未提供该段反汇编文件；仅 `dp_ldi_419.txt` 寄存器快照）。
- [缺失] RCH2 `DMA_DATA_ADDR0` 更新是否受 `DMA_CH_RD_SHADOW`（`0x0d0`）或 `CH_CTL` 某位控制；现有源码仅定义寄存器偏移，未给出语义。
- [缺失] `MCTL_RCH_FLUSH_EN(ch)` 4.19 中每通道后是否还需要 `MCTL_CTL_MUTEX_DBUF/OV/ITF` 或 `MCTL_CTL_CLEAR` 的配合。
- [缺失] 扫描源地址连续物理内存的约束（CMA/dma_alloc 对齐、pitch/stride、IOMMU bypass 与缓存一致性）；Panfrost framebuffer 的 `dma_addr` 是否满足 DSS DMA 对齐仍需实测确认。

---

## 2. RCH3 时钟门控与双缓冲使能（难题 #3）

### 2.1 已确认寄存器/实测值

1. **通道基址**：RCH3（G0）DMA 基址 = `0x38000`，`DMA_CH_CLK_SEL = 0x380e0`，`DMA_FBCD_CTRL_GATE = 0x3898c`（`0x38000 + 0x98c`），`DMA_DATA_ADDR0 = 0x38060`，`DMA_CH_CTL = 0x380d4`。[源码]
2. **当前建立 RCH3 双缓冲的尝试值**：`kirin_dp_dbuf_setup()` 在接管时写：
   - `GLB_MODULE_CLK_SEL`（`0x12300`）= `0x01800000`
   - `MODULE_CORE_CLK_SEL`（`0xa1034`）= `0x00030000`
   - RCH3 `DMA_CH_CLK_SEL`（`0x380e0`）= `0`
   - RCH3 `DMA_FBCD_CTRL_GATE`（`0x3898c`）= `0xc`
   - `MCTL_CTL_MUTEX_RCH(3)`（CTL0: `0x1083c`）= `1`
   - RCH3 DMA/DFC 全配置：`DMA_OFT_X0/Y0/X1/Y1`、`DMA_MASK0/1`、`DMA_STRETCH_SIZE_VRT=1079`、`DMA_CTRL=DMA_FMT_XRGB8888<<3`、`DMA_DATA_ADDR0`、`DMA_STRIDE0=0x1e0`、`DMA_BUF_CTRL=0xc`、`DMA_CH_CTL=0xf000|CH_CTL_EN(bit0)`、`DFC_DISP_SIZE=0x0437077f`、`DFC_DISP_FMT=0xa<<1`、`DFC_CTL_CLIP_EN=1`、`DFC_ICG_MODULE=1`、`DFC_BITEXT_CTL=2`，并设置 `MCTL_RCH_OV_OEN(3)`、`MCTL_RCH_FLUSH_EN(3)`、`MCTL_OV0_FLUSH_EN=0xd`。[源码]
3. **失败读数**（证据快照 + 当前日志）：
   - `DMA_DATA_ADDR0` 读回 `0x0`（预期 `0x78e00000` 或 `0x79600000`）
   - `DMA_CH_CTL` 读回 `0xf000`（bit0 `CH_CTL_EN` 未保持）
   - `DMA_CH_CLK_SEL` 读回 `0x0`，`DMA_FBCD_CTRL_GATE` 读回 `0xc`；setup 日志 `clk 0x0/0xc`
   - `MCTL_RCH_OV_OEN(3)` 与 `MCTL_RCH_OV0_SEL` 可保持/一致（`oen 0x102/0x102 sel 0xffffff2e/0xffffff2e`）
   - `MIF`: `0x0a000=1`（MIF_ENABLE），`0x0a060=1`（MIF_CH2 CTRL0=1），**MIF_CH3 CTRL0（`0x0a080`）未使能**；强行置 `MIF_CH3 CTRL0` + `MIF_CMD_RELOAD` 历史试验导致 underflow/黑屏。[实测]+[源码注释]。
4. **GLB_CLK / DISPLAY_GLB 实测**：`dmesg` KDUMP `12300=01800000 12304=ffffffff`，`a1034=00030000 a1038=ffffffff`；`dmesg` 打印 `GLB_CLK 12300+20`、`DISP_GLB a1000+40`；`kirin_clk_gating[]` 对 `DSS_GLB + GLB_MODULE_CLK_SEL` 写 `0x01800000`、对 `DSS_DISP_GLB + MODULE_CORE_CLK_SEL` 写 `0x00030000`，其余通道如 `0x28000/0x30000/0x38000/...` 写 `DMA_CH_CLK_SEL=0`，`DMA_FBCD_CTRL_GATE=0xc`（仅部分通道设置）。[实测]+[源码]
5. **时钟树速率（`clk_summary_selected.txt`）**：
   - `clk_edc0` = `553,333,334 Hz`；`clk_dss_axi_mm` = `103,750,000 Hz`；`aclk_dss` = `1,660,000,000 Hz`；`pclk_dss` = `237,142,857 Hz`；`clk_mmbuf` = `103,750,000 Hz`；`clk_ppll0_media` = `1,660,000,000 Hz`；`clk_ppll2_media` = `1,920,000,000 Hz`；`clk_ppll3_media` = `1,200,000,000 Hz`；`clk_ldi0` = `19,200,000 Hz`（不是 DP 像素时钟）；`clk_ldi1` = `1,290,000,000 Hz`；`clk_dpctrl_16m` = `16,000,000 Hz`；`aclk_dpctrl` = `207,500,000 Hz`。[实测]
6. **MEDIA1_CRG 相关**：现有归档分析记录 W515 实际节点为 `media1_crgctrl@0xE8601000`（`compatible="hisilicon,media1-crg"`）；`clk_edc0` 门控/分频路径：gate `+0x00` bit15、divider `+0x68` bits[5:0]（div=1..64，hiword）、gate `+0x84` bit7、mux `+0x68` bits[9:6]；`sel_edc0_pll` 当前选 `clk_ppll0_media`（1660 MHz）。该组偏移来自历史分析文档而非本轮新反汇编。[已知分析]

### 2.2 已知/候选 RCH3 时钟与双缓冲使能位表

| 目标 | 寄存器/偏移 | 已知值/掩码 | 状态 |
| --- | --- | --- | --- |
| 模块全局时钟选择 | `GLB_MODULE_CLK_SEL` `0x12300` | UEFI/当前 `0x01800000`（bits23/24 置位）；`0x12304=0xffffffff` | [实测]；精确 bit 字段含义 [缺失] |
| 显示核心时钟选择 | `MODULE_CORE_CLK_SEL` `0xa1034` | `0x00030000`（bits16/17） | [实测]；精确 bit 字段含义 [缺失] |
| RCH3 通道时钟选择 | `DMA_CH_CLK_SEL` `0x380e0` | 当前写 0 / 读回 0；相邻通道同偏移 | [实测]；bit[?] 时钟源/门控定义 [缺失] |
| RCH3 FBCD 门控 | `DMA_FBCD_CTRL_GATE` `0x3898c` | 当前写 `0xc` / 读回 `0xc` | [实测]；gate bit 定义 [缺失] |
| RCH3 MIF 通道使能 | `MIF_CH3 CTRL0` `0xa000 + 0x20*(3+1) = 0xa080`（bit0） | UEFI: CH2 `0xa060=1`；CH3 未使能；强写+MIF reload 导致 underflow | [实测]+[实测] |
| 每通道 MCTL mutex | CTL0 `MCTL_CTL_MUTEX_RCH(3)` `0x1083c` | ch2 `0x10838=1` 可保持；ch3 写 `1` 但 DMA 仍失败 | [实测]；需确认持锁顺序 |
| 单通道刷新使能 | `MCTL_RCH_FLUSH_EN(3)` `0x1010c` | 写 1；4.19 快照 MCTL_SYS 0x20000 状态未解码 | [源码]+[缺失] |
| OVL 选通位 | `MCTL_RCH_OV_OEN(3)` `0x160+12=0x1016c`；`MCTL_RCH_OV0_SEL` `0x180` | ch2 OEN=0x102；sel nibble layer0=ch2 | [实测]+[源码] |
| 双缓冲使能语义 | `MCTL_CTL_MUTEX_DBUF` `0x010`、`MCTL_CTL_MUTEX_OV` `0x018`、`MCTL_CTL_CLEAR` `0x058` | 定义存在，未见 RCH3 专用位真值 | [源码]+[缺失] |

### 2.3 结论与待补齐（#3）

- 目前证据只能证明：**RCH3 的 `DMA_CH_CLK_SEL=0x0`、`FBCD_CTRL_GATE=0xc` 是“配置后读回值”，但 `DMA_CH_CTL` bit0 和 `DMA_DATA_ADDR0` 不保持，根因位于 RCH3 通道时钟/门控或 MIF 通道使能未真正打开**；`GLB_MODULE_CLK_SEL=0x01800000`、`MODULE_CORE_CLK_SEL=0x00030000` 并非 RCH3 的充分条件。[实测]
- 不能通过直接复制 `MIF_CH2` 经验写 `MIF_CH3 CTRL0=1` + `MIF_CMD_RELOAD` 解决（历史 #91/Stage30 已实测导致 underflow 黑屏）。[实测]
- [缺失] 需要从 4.19 离线反汇编或归档二进制中补齐：
  1. `dss_inner_clk_common_enable` / `dpe_init` 对 `GLB_CLK (0x12300)` 与 `DISPLAY_GLB (0xa1034)` 的逐 bit 写序列（何时、哪些通道 bit 置 1/清 0、延时）；
  2. RCH3 `DMA_CH_CLK_SEL (0x380e0)` 与 `DMA_FBCD_CTRL_GATE (0x3898c)` 的字段定义、时钟源/mux/div 掩码；
  3. RCH3 所属 MIF 通道 `0xa080` 的使能位、顺序与 `MIF_CMD_RELOAD` 的安全时机；
  4. RCH3 双缓冲的 `MCTL_CTL_MUTEX_RCH(3)`/`MCTL_CTL_MUTEX_DBUF`/`MCTL_RCH_FLUSH_EN(3)` 锁存序列与 OVL 切换时序；
  5. `clk_edc0`/`clk_mmbuf`/`clk_dss_axi_mm` 与 RCH3 通道时钟的父子关系（`clk_summary_selected.txt` 仅给出速率，未给出 RCH3 专用时钟节点名）。

---

## 3. 独立冷启与桥接复位序列（难题 #4 & #5）

### 3.1 当前驱动实际序列（Stage30-RC5 源码注释/代码）

1. **电源域与时钟顺序（`kirin990_power.c`）**：
   - `kirin_power_init()`：获取 `regulator_media_subsys`、`regulator_vivobus`、`regulator_dsssubsys`；核心时钟 bulk（顺序 `clk_dss_axi_mm`、`aclk_dss`、`pclk_dss`、`clk_edc0`），以及 DSI 时钟 `clk_txdphy0_ref`、`clk_txdphy0_cfg`、`pclk_dsi0`。
   - `output_dp=true`（W515）时当前代码**故意跳过** media/vivobus supply、DSS core clocks、DSS supply 的 enable，日志：`DP: leaving UEFI's media/vivobus supplies alone` / `leaving UEFI's DSS clocks alone` / `leaving UEFI's DSS supply alone`。[实测日志]
   - 非 DP 路径按 vendor `dpe_on()` 顺序：`media` → `vivobus` → clocks → `dss` supply；`kirin_dss_power_on(level)` 按 `KIRIN_OFF_ALL/CLOCKS/DSS` 分级恢复；`power_off` 先把 `pri_clk/mmbuf_clk` 设为低速率 `DSS_OFF_RATE=104MHz` 再关 DSS/clocks/domain。
2. **DSS 寄存器初始化（`kirin_dss_hw_init()`，vendor `dpe_init` + `hisi_overlay_on`）**：
   - 低功耗时钟门控表 `kirin_clk_gating[]` 写 `GLB_MODULE_CLK_SEL=0x01800000`、`MODULE_CORE_CLK_SEL=0x00030000`、各模块 `CLK_SEL=0`、部分通道 `FBCD_GATE=0xc`、`SMMU_LP_CTRL=1`、`MIF_CLK_CTL=1` 等；
   - DP 专用门控：`DSS_OVL1+OV8_CLK_SEL=0x60748=0`、`DSS_DP_LDI0+0x258=0xe`、`DSS_PIPE_SW_DP+0x24/+0x64=0`、`0xc2014=0`、`0xce05c=0`；
   - DBUF `kirin_init_dbuf(k, m)` 使用 `DBUF_DEPTH=2560`、`FRM_SIZE=hdisplay*vdisplay`、`FRM_HSIZE=hdisplay-1`、阈值按 70/80/90/95% 计算；4.19 快照 `DBUF_FRM_HSIZE=0x437 (1080-1)` 与当前 `hdisplay-1` 语义不一致（[实测]+[缺失]，不能直接套用到多分辨率/冷启）。
   - MIF 使能 `MIF_ENABLE bit0`，遍历 `MIF_CH(0..11) CTRL0 bit0=1`，`MIF_CMD_RELOAD bit0=1`；`SMMU_SCR` 写入 `k->smmu_scr`（UEFI 快照 `0x000f8001`，全局 bypass），`SMMU_LP_CTRL bit0=1`、`SMMU_CB_TTBCR bit0=1`；
   - MCTL 实例：`MCTL_CTL_EN=1`、`MUTEX_ITF=2`（DP）、`DBG=0x00b13a00`、`TOP=3`（DP），各通道 OEN/mutex/DMA_CH_CTL 清理，OVL 默认值/背景/层初始化，`MCTL_RCH_OV0_SEL=0xffffffff`（DP）、`OV0_FLUSH_EN=0xd`；
   - DP LDI 编程：`kirin_dp_ldi_program()` 写时序寄存器 `+0x00/+0x04/+0x08/+0x0c/+0x10/+0x14/+0x50` 及静态表 `misc[]`（含 `+0x024` 使能清零、`+0x03c=0x3003`、`+0x040=0x80080`、`+0x074=0x3ff00000`、`+0x11c=0x12c`、`+0x120=0x109` 等），最后 `DP_LDI_CTRL=0`；首次 flush 时 `kirin_dp_ldi_enable()` 写 `0xec1`。[源码]+[实测]
3. **Takeover 约束（W515 当前实际运行路径）**：
   - probe 读 DP_LDI_CTRL bit0=`0xec1` 判定运行态，调用 `kirin_takeover()`；不关 DSS 电源域、不清 UEFI overlay；`kirin_cold()` 仅作为无 UEFI 画面时兜底，但会丢失安全固件配置的 OVL 状态（历史实测）。
   - `dp_pipe` 路径 `kirin_crtc_atomic_disable()` 强制 `level=KIRIN_OFF_NONE`，避免 DSS 掉电，保持 UEFI pipeline alive。[源码+历史实测]
4. **桥接器与 4.19 行为（历史静态逆向归档 §2.6.74）**：
   - `PS176`：4.19 `dp2hdmi_i2c_probe` 匹配 `dp2hdmi,ps176` AND `dp2hdmi,rtd2172`；`enable-video-stream=1` 时通过 regmap 写 I2C 寄存器 `0x04` 的 `bit4`（`regmap_update_bits_base(..., addr=0x04, mask=0x10, val=enable?1:0)`）；当前 W515 `i2c-4 0x48 (ps176)` 存在但 6.18 无 PS176 驱动绑定，sysfs 仅 `name=ps176`，无 probe 日志；无完整 PS176 上电/复位寄存器表。[已知分析]+历史记录
   - `RTD2172`：`dp2hdmi,rtd2172`（I2C `0x35`）由当前 `kirin990_dp.c` 走 `dw_dp_bind` + `next_bridge`；4.19 的独立 `rtd2172` 驱动仅做 `EC_HDMI_VDD_ON`/`EC_1V1_EN` regulator enable，无 I2C 寄存器初始化表；当前 DT `enable-video-stream=0`（该位不控 RTD2172）。[已知分析]
   - `LT9711A`：4.19 存在 `lt,lt9711a` 驱动，提供 `lt9711_aux_transfer`/`lt9711a_get_edid` 与桌面桥 GPIO 时序；W515 当前实际使用路径为 PS176/RTD2172，LT9711A 为空置转接卡输出，当前证据未给出其完整复位寄存器序列。[已知分析]+[缺失]
   - DPTX：4.19 快照 `CCTL=0x12`、`VSAMPLE=0x00210020`（DUAL_PIXEL）、`VIDEO_CONFIG1/2/3=0x07800460/0x002D0438/0x002C0058`、`PHYIF=0x360`（2 lanes, HBR2）；当前 `kirin990_dp.c` 设置 `max_link_rate=540000`、`pixel_mode=DW_DP_MP_DUAL_PIXEL`（注意当前 `skip_link_train=false`，与 4.19 真实链路训练/PHY 初始化存在差异）。[实测]+[源码]

### 3.2 独立冷启建议操作顺序（待补齐真值后实施）

```text
Phase 0：上电与复位域
  0.1 media1_crg@0xe8601000 时钟/PLL 配置（clk_ppll0_media 1660MHz 或按模式分频）
  0.2 打开 regulator_media_subsys → regulator_vivobus → regulator_dsssubsys（按 vendor dpe_on 顺序）
  0.3 使能 core clocks：clk_dss_axi_mm → aclk_dss → pclk_dss → clk_edc0；再 mmbuf
  0.4 释放 DSS/DP/PHY 复位（PERI_CRG 等），等待稳定
Phase 1：DSS 内部初始化
  1.1 写 GLB/DISP_GLB 时钟门控表（0x12300=0x01800000, 0xa1034=0x00030000, 通道 CLK_SEL/FBCD_GATE）
  1.2 SMMU bypass（0x80000=0x000f8001-like）、MIF_ENABLE、各 MIF 通道、MIF reload
  1.3 DBUF 初始化（阈值按模式/深度；待确认 DBUF_FRM_HSIZE 语义）
  1.4 MCTL_CTL1/OVL1 或 CTL0/OVL0 初始化；RCH2（或 RCH3）DMA/DFC 初始化
Phase 2：LDI 与 DPTX
  2.1 kirin_dp_ldi_program(mode) → DP_LDI_CTRL=0xec1
  2.2 DPTX core init/soft reset（0xf8500000: +0x204 bits[4:0] etc.）、PHYIF/PHY power on、2-lane HBR2 链路训练
  2.3 VIDEO_CONFIG/VSAMPLE 按 4.19 快照配置（DUAL_PIXEL；MSA/SDP 颜色）
Phase 3：桥接器
  3.1 RTD2172 EC_HDMI_VDD_ON / EC_1V1_EN 上电时序
  3.2 PS176 I2C 上电/复位序列及 video stream 0x04 bit4=1（当前仅知该位）
  3.3 LT9711A 仅在检测到该桥时按其 AUX/EDID/GPIO 序列初始化
Phase 4：验证
  4.1 DP_LDI underflow=0、vblank 中断增长、RCH2 DMA 地址/DFC_FMT 正确
  4.2 完整寄存器快照与 UEFI/4.19 亮屏基线逐项 diff（含 DPTX、LDI、DBUF、MCTL、桥接 I2C）
```

### 3.3 独立冷启缺失项清单（#4 & #5）

- [缺失] **MEDIA1_CRG 完整寄存器写入序列**：现有证据只有 `clk_summary_selected.txt` 的时钟速率和归档分析中的 `0xe8601000` 偏移摘要，没有 4.19 `dpe_init/dss_on` 逐寄存器写值/延时反汇编。需要离线反汇编归档的 4.19 内核/镜像，补齐 gate/div/mux/复位与微秒级等待顺序。
- [缺失] **DSS 复位/解复位序列**：包括 `GLB_CLK`/`DISPLAY_GLB` 各通道 bit、`SMMU`/`MIF` 使能、`MIF_CMD_RELOAD` 安全时机；当前把 `MIF_CH3` 强行使能会黑屏，说明 MIF 初始化顺序尚不完整。
- [缺失] **RCH3 时钟门控真值**：见 §2.3 清单。
- [缺失] **DP_LDI 多分辨率水位/静态表**：当前 `0x11c/0x120` 在 UEFI 快照出现 `0x187/0x1e7` 与 `0x3a2/0x2a4` 两组不同值，4.19 亮屏态为 `0x12c/0x109`；没有各分辨率的原厂值/公式，Stage31 因此只采用软件缩放、不改硬件时序。
- [缺失] **DBUF_FRM_HSIZE 语义**：4.19 快照 `0x437` 暗示可能写 `vdisplay-1`，当前源码写 `hdisplay-1=0x77f`；必须从 4.19 `init_dbuf` 反汇编确认。
- [缺失] **桥接器完整复位/初始化**：PS176 仅知 I2C `0x04 bit4` 视频流控制；LT9711A 仅有驱动存在性记录；RTD2172 仅知 EC 电源轨；缺少上电延时、复位 GPIO、I2C 寄存器表、DP AUX/DPCD 重训练状态机。
- [缺失] **s2idle 唤醒恢复**：当前 `kirin990_dss_suspend/resume` 并未覆盖完整 `MEDIA1_CRG → DSS → DPTX → 桥接` 断电重上电序列；证据中无 s2idle 正常/异常寄存器 diff。
- [缺失] **正常态 vs 黑屏态全寄存器 diff**：需将 KDUMP 扩展到 `DSS+DP_LDI+DPTX+桥接 I2C`，与 `dp_ldi_419.txt` 和 UEFI 基线逐项对比，定位掉线位。

---

## 4. 本轮结论

1. **零拷贝（#2）**：RCH2 地址寄存器确认为 `DMA_DATA_ADDR0=0x20060`，单通道锁存必需 `MCTL_RCH_FLUSH_EN(2)=0x10108` + MCTL mutex；但“每帧动态改写”仍受影子锁存/未知 latch 位阻塞，必须先补齐 4.19 `rch_setup/mif_config` 反汇编，不能直接在生产驱动中启用。[实测+缺失]
2. **RCH3 双缓冲（#3）**：`DMA_CH_CLK_SEL=0x380e0`、`DMA_FBCD_CTRL_GATE=0x3898c` 的候选值已记录（`0`/`0xc`），`GLB_MODULE_CLK_SEL=0x12300=0x01800000`、`MODULE_CORE_CLK_SEL=0xa1034=0x00030000` 是当前门控基线；但 MIF_CH3/通道时钟 enable 真值缺失，继续维持单缓冲软件 blit 为安全基线。[实测+缺失]
3. **独立冷启/桥接复位（#4/#5）**：当前 W515 仍运行 UEFI takeover 态；本地证据未包含 `MEDIA1_CRG`/`dss_on`/`dpe_init` 的完整 4.19 反汇编，PS176 仅知 `0x04 bit4`、RTD2172 仅电源轨、LT9711A 仅有驱动线索。上述缺失项需在后续离线逆向中补齐后，才可编写并实机验证脱离 UEFI 的冷启/唤醒序列。
4. 本文档所有硬件真值均来自上述只读证据快照与现有源码注释；**未对 `/dev/sdc`、`/dev/sdd*`、`/mnt/Kylin_2403` 执行任何访问/挂载/写入**，未修改任何硬件寄存器。
