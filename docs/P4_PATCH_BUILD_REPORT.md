# W515 P4 遗留内核补丁隔离编译验证报告（Noon Lab 20261223）

## 1. 隔离环境

- 工作目录：`<WORKSPACE>/noon_lab_20261223/kernel_build_isolated/`
- 源码：由 `overnight_lab_20261223/linux-6.18.68-w515-patched-src.tar.xz`
  （SHA256 `18b2c02e7acee51f18f991e497b95d5dcee271cf8e854acd554d1cdbfda76765`）解压到
  `kernel_build_isolated/linux-6.18.68`，**未修改 `/boot`、`/boot/efi`、运行中的源码工作区或 golden**
- 配置：复制当前 `/proc/config.gz` 解压为 `.config`（250,916 字节）；`make ARCH=arm64 olddefconfig` 无变更
- 工具链：宿主机 native gcc/make（arm64），`make ARCH=arm64 -j6 Image`

## 2. 补丁应用结果

| 补丁 | 文件 | dry-run/apply | 备注 |
| --- | --- | --- | --- |
| `multi-resolution-dynamic-timing.patch` | `kirin990_dss_regs.h`、`kirin990_drv.h`、`kirin990_drv.c`、`kirin990_power.c` | rc=0（apply） | `kirin990_drv.h` Hunk #2 succeeded at 269 with fuzz 2 |
| `tca-state-machine-fix.patch` | `phy-kirin990-usb3.c` | rc=0（apply） | Hunk #7 succeeded at 1076 (offset 42 lines) |

无 `.rej` 文件；仅生成 `.orig` 备份。

## 3. 第一次编译（原始补丁，无修改）

- 日志：`t3_build.log`（13:27:20 ~ 13:38:22，约 11 分钟）
- 结果：**rc=2，errors=1，warnings=4**
- 唯一编译错误：
  ```text
  drivers/gpu/drm/hisilicon/kirin990/kirin990_power.c:339:71:
  error: 'const struct drm_display_mode' has no member named 'vrefresh'
  ```
  原因：6.18 的 `struct drm_display_mode` 已不再直接提供 `vrefresh` 成员，需使用
  `drm_mode_vrefresh(m)`（`include/drm/drm_modes.h:531` 已声明并导出）。
- TCA 补丁对应 `drivers/phy/hisilicon/phy-kirin990-usb3.o` 在本次构建中 **编译成功**，无错误/警告。

## 4. 一行适配后的定向与完整编译

- 仅在隔离源码树内改动（diff 保存为 `P4_multi_res_vrefresh_fix.diff`）：
  ```diff
  - k->pri_rate, got, m->hdisplay, m->vdisplay, m->vrefresh);
  + k->pri_rate, got, m->hdisplay, m->vdisplay, drm_mode_vrefresh(m));
  ```
- 定向编译（`t3_targeted_after_fix.log`）：
  ```text
  targeted_rc=0
  CC drivers/phy/hisilicon/phy-kirin990-usb3.o
  CC drivers/gpu/drm/hisilicon/kirin990/kirin990_power.o
  CC drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.o
  CC drivers/gpu/drm/hisilicon/kirin990/kirin990_dsi.o
  ```
- 完整 Image 编译（`t3_build_fixed.log`，13:39 ~ 13:52:12）：
  ```text
  build_rc=0
  warnings=5 errors=0
  OBJCOPY arch/arm64/boot/Image
  Image.P4-test: 32,946,688 字节
  SHA256: a1e051ceee93476ba91490075a2887ddc6009e2b830c8626a21974c018abedb2
  ```
  注意：该 Image 含 multi-resolution + TCA 改动，**未部署**，与运行中 #33 Image（`7900c80c...`）不同，仅为编译可行性验证。

### 编译警告（5 条）
```text
sound/soc/hisilicon/hi6405/codec/pga_widget.c:487:5: warning: no previous prototype for 'adcl0_power_event'
sound/soc/hisilicon/hi6405/codec/pga_widget.c:533:5: warning: no previous prototype for 'adcr0_power_event'
sound/soc/hisilicon/hi6405/codec/single_drv_widget.c:36:6: warning: no previous prototype for 'audio_play_drv_disable'
sound/soc/hisilicon/hi6405/codec/single_pga_widget.c:220:6: warning: no previous prototype for 'audio_play_pga_disable'
drivers/gpu/drm/hisilicon/kirin990/kirin990_dp.c:16:5: warning: no previous prototype for 'kirin990_dp_bind'
```
前 4 条为既有 hi6405 代码告警；第 5 条 `kirin990_dp_bind` 原型在 `kirin990_drv.h:275` 存在，
属既有 include/告警上下文问题，非本次两个补丁引入的编译错误。

## 5. 清理与磁盘

- `make ARCH=arm64 clean` 已执行（`t3_clean_fixed.log`），隔离源码树回落至 1.8G；
- 保留：`Image.P4-test`（32,946,688 字节）、`.sha256`、构建日志、补丁 diff、`.config`；
- 根分区 `/dev/sde5`：11G 可用（≥8G）；`<LIBVIRT_IMAGES>`：107G 可用；
- 编译进程已全部退出。

## 6. 可行性结论

- `tca-state-machine-fix.patch`：**可直接编译通过**，无签名/符号冲突；仍需硬件运行验证。
- `multi-resolution-dynamic-timing.patch`：**可行但需一行 6.18 API 适配**
  （`m->vrefresh` → `drm_mode_vrefresh(m)`，已给出 diff），适配后完整 Image 零错误编译通过。
- 两份补丁均**未部署**，未写 `/boot/efi`，未重启；建议后续在维护窗口把
  `P4_multi_res_vrefresh_fix.diff` 合并回补丁后再做隔离运行测试。
