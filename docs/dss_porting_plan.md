# W515 DSS 显示链路只读比对与移植蓝图

- 生成时间: 2026-12-19 07:00:44
- 生成方式: 只读检索 <ROOT_MOUNT> + 当前 6.18.54-w515 源码；未修改任何正式镜像、/boot/efi 或 golden

## 1. 待解决的两项缺失机制（来自 HANDOVER 封板记录）
1. **RTD2172 桥片硬件复位/上电时序及完整 2-lane HBR2 链路训练**（热重启/冷复位黑屏根因）
2. **DP AUX 通道读取 EDID、动态分辨率切换 modeset、HPD 热插拔重训练状态机**

## 2. 原厂/历史代码只读检索候选文件（<ROOT_MOUNT>）
```text
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/modroot/lib/modules/6.18.54-w515/kernel/drivers/gpu/drm/tidss/tidss.ko
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/include/config/DRM_TIDSS
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/include/config/DRM_MSM_MDSS
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/include/config/DRM_HISI_KIRIN
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/include/config/EXYNOS_AUDSS_CLK_CON
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/include/config/DRM_HISI_HIBMC
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_crtc.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss.mod.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss.mod.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_dispc.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss.ko.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_drv.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_dispc.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss.mod.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_plane.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_crtc.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_kms.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_oldi.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_scale_coefs.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_encoder.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_encoder.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_kms.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss.mod
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_oldi.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss.ko
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_drv.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_scale_coefs.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss_irq.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_irq.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss.mod.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/tidss_plane.o
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/w515-build/obj/drivers/gpu/drm/tidss/.tidss.o.cmd
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/include/video/omapfb_dss.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/include/dt-bindings/clock/exynos-audss-clk.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/include/dt-bindings/clock/s5pv210-audss.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/include/linux/platform_data/omapdss.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/msm/disp/dpu1/dpu_hw_mdss.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/msm/registers/display/mdss.xml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/msm/msm_mdss.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_dss_regs.h.bak-vblank-dbuf
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_dss_regs.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/omapdrm/dss/omapdss.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/omapdrm/dss/dss.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/omapdrm/dss/dss.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_drv.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_kms.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_scale_coefs.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_oldi.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_crtc.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_oldi.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_drv.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_plane.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_irq.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_plane.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_dispc.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_scale_coefs.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_kms.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_dispc.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_crtc.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_irq.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_encoder.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_encoder.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/tidss/tidss_dispc_regs.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/video/fbdev/omap2/omapfb/dss/dss-of.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/video/fbdev/omap2/omapfb/dss/dss_features.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/video/fbdev/omap2/omapfb/dss/dss_features.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/video/fbdev/omap2/omapfb/dss/dss.h
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/video/fbdev/omap2/omapfb/dss/dss.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/video/fbdev/omap2/omapfb/dss/omapdss-boot-init.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/clk/samsung/clk-s5pv210-audss.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/clk/samsung/clk-exynos-audss.c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sar2130p-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm8350-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm6115-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,msm8998-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm8650-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm8250-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sdm845-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,x1e80100-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm8550-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sc8280xp-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm6350-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm6150-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm8450-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sc7180-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm6375-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sa8775p-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sc8180x-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm6125-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm8750-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm8150-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/mdss-common.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sc7280-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sm7150-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,sdm670-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/msm/qcom,qcm2290-mdss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,j721e-dss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,dra7-dss.txt
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,k2g-dss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,omap5-dss.txt
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,am65x-dss.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,omap3-dss.txt
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,omap4-dss.txt
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,omap-dss.txt
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/display/ti/ti,omap2-dss.txt
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/clock/samsung,s5pv210-audss-clock.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/devicetree/bindings/clock/samsung,exynos-audss-clock.yaml
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/Documentation/arch/arm/omap/dss.rst
<ROOT_MOUNT>/lib/modules/6.18.54-w515/kernel/drivers/gpu/drm/tidss/tidss.ko
```

## 3. 关键符号命中（只读）
```text
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin/kirin_drm_drv.c:192:	/* init kms poll for handling hpd */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-build9s1:753: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-build9s1:1105:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c:1248: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c:1706:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_dp.c:5: * trained it (DP4), so the bridge skips link training and only enables
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_dp.c:23:		.max_link_rate = 270000,	/* HBR2 */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_dp.c:25:		.skip_link_train = true,	/* reuse the UEFI-trained DP4 link */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:58:#define SN_HPD_DISABLE		0x5c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:59:#define   HPD_DISABLE		BIT(0)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:129:/* semi-automatic link training ends in normal mode, or main link off on failure */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:146: * (the panel's EDID), as mainline ti_sn_aux_transfer(): returns the number
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:152:	u8 type = request & ~(DP_AUX_I2C_MOT | DP_AUX_I2C_WRITE_STATUS_UPDATE);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:153:	bool write = type == DP_AUX_NATIVE_WRITE || type == DP_AUX_I2C_WRITE;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:159:	if (type != DP_AUX_NATIVE_WRITE && type != DP_AUX_I2C_WRITE &&
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:160:	    type != DP_AUX_NATIVE_READ && type != DP_AUX_I2C_READ)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:163:	*reply = DP_AUX_NATIVE_REPLY_ACK;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:187:		*reply = type == DP_AUX_I2C_READ || type == DP_AUX_I2C_WRITE ?
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:188:			 DP_AUX_I2C_REPLY_NACK : DP_AUX_NATIVE_REPLY_NACK;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:210:	return reply == DP_AUX_NATIVE_REPLY_ACK && ret == len ? 0 : -EIO;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:213:/* drm_dp_aux transfer, for DDC (EDID) over the bridge's AUX channel */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:225: * Read the panel's EDID once, for the connector's physical size and identity
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:240:		drm_warn(&k->drm, "no EDID from the panel\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:245:	drm_info(&k->drm, "panel EDID: %s, %u x %u cm image size\n", name,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:259:	int ret = sn_aux(k, DP_AUX_NATIVE_WRITE, addr, &val, 1);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:290:		SN_DSIA_CLK_FREQ, SN_ENH_FRAME, SN_DATA_FORMAT, SN_HPD_DISABLE,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:312:	ret = sn_aux(k, DP_AUX_NATIVE_READ, DP_SINK_COUNT, dpcd, sizeof(dpcd));
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:352:	sn_update(k, SN_HPD_DISABLE, HPD_DISABLE, HPD_DISABLE);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:361: * Gbps, DP PLL, semi-automatic link training, then the video timing and the
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:398:		drm_warn(&k->drm, "eDP link training attempt %d failed (%d)\n", i + 1, v);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_edp.c:565:	/* DDC over AUX for the EDID; not registered: nothing else may use it while the panel is off */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-vblank-dbuf:1028: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-vblank-dbuf:1424:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-graduate-align:1252: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-graduate-align:1691:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-pre-dirtyfb-vblank:1248: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-pre-dirtyfb-vblank:1682:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-pre-dirtyfb-event:1248: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-pre-dirtyfb-event:1682:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-build9s2p10:1060: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-build9s2p10:1454:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_power.c:519: * values measured on the working 4.19 + rtd2172 1920x1080@60 pipeline.
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-build9s2p11:1071: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-build9s2p11:1467:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-blit16:1008: * enable), eDP link training and stream (bridge enable). The LDI starts in
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990/kirin990_drv.c.bak-blit16:1404:	/* size and identity from the panel's EDID, the mode from the running pipeline */
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:28:static int hibmc_dp_link_training_configure(struct hibmc_dp_dev *dp)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:108:static int hibmc_dp_link_training_cr_pre(struct hibmc_dp_dev *dp)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:110:	u8 *train_set = dp->link.train_set;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:114:	ret = hibmc_dp_link_training_configure(dp);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:125:	ret = hibmc_dp_serdes_set_tx_cfg(dp, dp->link.train_set);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:148:	if (memcmp(dp->link.train_set, train_set, HIBMC_DP_LANE_NUM_MAX)) {
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:149:		memcpy(dp->link.train_set, train_set, HIBMC_DP_LANE_NUM_MAX);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:186:		drm_dbg_dp(dp->dev, "dp link training reduce to 1 lane\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:189:		drm_err(dp->dev, "dp link training reduce lane failed, already reach minimum\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:198:static int hibmc_dp_link_training_cr(struct hibmc_dp_dev *dp)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:213:		drm_dp_link_train_clock_recovery_delay(dp->aux, dp->dpcd);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:222:			drm_dbg_dp(dp->dev, "dp link training cr done\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:235:		ret = hibmc_dp_serdes_set_tx_cfg(dp, dp->link.train_set);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:239:		ret = drm_dp_dpcd_write(dp->aux, DP_TRAINING_LANE0_SET, dp->link.train_set,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:242:			drm_dbg_dp(dp->dev, "Update link training failed\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:249:	drm_err(dp->dev, "dp link training clock recovery 80 times failed\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:255:static int hibmc_dp_link_training_channel_eq(struct hibmc_dp_dev *dp)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:266:		drm_dp_link_train_channel_eq_delay(dp->aux, dp->dpcd);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:283:			drm_dbg_dp(dp->dev, "dp link training eq done\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:289:		ret = hibmc_dp_serdes_set_tx_cfg(dp, dp->link.train_set);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:294:					dp->link.train_set, dp->link.cap.lanes);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:296:			drm_dbg_dp(dp->dev, "Update link training failed\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:339:int hibmc_dp_link_training(struct hibmc_dp_dev *dp)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:359:		ret = hibmc_dp_link_training_cr_pre(dp);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:363:		ret = hibmc_dp_link_training_cr(dp);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_link.c:374:		ret = hibmc_dp_link_training_channel_eq(dp);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:39:		value = readl(dp->base + HIBMC_DP_AUX_RD_DATA0 + i * HIBMC_BYTES_IN_U32);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:62:		writel(value, dp->base + HIBMC_DP_AUX_WR_DATA0 + i * HIBMC_BYTES_IN_U32);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:86:	aux_status = readl(dp->base + HIBMC_DP_AUX_STATUS);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:96:	if (msg->reply != DP_AUX_NATIVE_REPLY_ACK)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:102:	case DP_AUX_NATIVE_WRITE:
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:104:	case DP_AUX_I2C_WRITE | DP_AUX_I2C_MOT:
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:109:	case DP_AUX_NATIVE_READ:
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:110:	case DP_AUX_I2C_READ | DP_AUX_I2C_MOT:
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:134:	writel(0, dp->base + HIBMC_DP_AUX_WR_DATA0);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:135:	writel(0, dp->base + HIBMC_DP_AUX_WR_DATA1);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:136:	writel(0, dp->base + HIBMC_DP_AUX_WR_DATA2);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:137:	writel(0, dp->base + HIBMC_DP_AUX_WR_DATA3);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:142:	writel(aux_cmd, dp->base + HIBMC_DP_AUX_CMD_ADDR);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:145:	hibmc_dp_reg_write_field(dp, HIBMC_DP_AUX_REQ, HIBMC_DP_CFG_AUX_REQ, 0x1);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:146:	ret = readl_poll_timeout(dp->base + HIBMC_DP_AUX_REQ, val,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:158:	hibmc_dp_reg_write_field(dp->dp_dev, HIBMC_DP_AUX_REQ, HIBMC_DP_CFG_AUX_SYNC_LEN_SEL, 0x0);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:159:	hibmc_dp_reg_write_field(dp->dp_dev, HIBMC_DP_AUX_REQ, HIBMC_DP_CFG_AUX_TIMER_TIMEOUT, 0x1);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_aux.c:160:	hibmc_dp_reg_write_field(dp->dp_dev, HIBMC_DP_AUX_REQ, HIBMC_DP_CFG_AUX_MIN_PULSE_NUM,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_comm.h:46:	int hpd_status;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_comm.h:68:int hibmc_dp_link_training(struct hibmc_dp_dev *dp);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:213:void hibmc_dp_hpd_cfg(struct hibmc_dp *dp)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:217:	hibmc_dp_reg_write_field(dp_dev, HIBMC_DP_AUX_REQ, HIBMC_DP_CFG_AUX_SYNC_LEN_SEL, 0x0);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:218:	hibmc_dp_reg_write_field(dp_dev, HIBMC_DP_AUX_REQ, HIBMC_DP_CFG_AUX_TIMER_TIMEOUT, 0x1);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:219:	hibmc_dp_reg_write_field(dp->dp_dev, HIBMC_DP_AUX_REQ, HIBMC_DP_CFG_AUX_MIN_PULSE_NUM, 0x9);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:253:		ret = hibmc_dp_link_training(dp_dev);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:255:			drm_err(dp->drm_dev, "dp link training failed, ret: %d\n", ret);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:325:bool hibmc_dp_check_hpd_status(struct hibmc_dp *dp, int exp_status)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:330:	ret = readl_poll_timeout(dp->dp_dev->base + HIBMC_DP_HPD_STATUS, status,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:331:				 FIELD_GET(HIBMC_DP_HPD_CUR_STATE, status) == exp_status,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:334:		drm_dbg_dp(dp->drm_dev, "wait hpd status timeout");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.c:338:	dp->dp_dev->hpd_status = exp_status;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.h:17:enum hibmc_hpd_status {
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.h:18:	HIBMC_HPD_OUT,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.h:19:	HIBMC_HPD_IN,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.h:66:void hibmc_dp_hpd_cfg(struct hibmc_dp *dp);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_hw.h:69:bool hibmc_dp_check_hpd_status(struct hibmc_dp *dp, int exp_status);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:7:#define HIBMC_DP_AUX_CMD_ADDR			0x50
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:9:#define HIBMC_DP_AUX_WR_DATA0			0x54
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:10:#define HIBMC_DP_AUX_WR_DATA1			0x58
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:11:#define HIBMC_DP_AUX_WR_DATA2			0x5c
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:12:#define HIBMC_DP_AUX_WR_DATA3			0x60
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:13:#define HIBMC_DP_AUX_RD_DATA0			0x64
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:15:#define HIBMC_DP_AUX_REQ			0x74
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:21:#define HIBMC_DP_AUX_STATUS			0x78
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:27:#define HIBMC_DP_HPD_STATUS			0x98
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/dp/dp_reg.h:28:#define HIBMC_DP_HPD_CUR_STATE		GENMASK(7, 4)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:18:#define DP_MASKED_SINK_HPD_PLUG_INT	BIT(2)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:67:		if (dp_dev->hpd_status != HIBMC_HPD_IN) {
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:84:	    dp_dev->downstream_ports[0] & DP_DS_PORT_HPD) {
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:188:irqreturn_t hibmc_dp_hpd_isr(int irq, void *arg)
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:197:	if (priv->dp.irq_status & DP_MASKED_SINK_HPD_PLUG_INT) {
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:198:		drm_dbg_dp(&priv->dev, "HPD IN isr occur!\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:199:		hibmc_dp_hpd_cfg(&priv->dp);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:200:		exp_status = HIBMC_HPD_IN;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:202:		drm_dbg_dp(&priv->dev, "HPD OUT isr occur!\n");
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:204:		exp_status = HIBMC_HPD_OUT;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:207:	if (hibmc_dp_check_hpd_status(&priv->dp, exp_status))
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:208:		drm_connector_helper_hpd_irq_event(&priv->dp.connector);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_dp.c:255:	connector->polled = DRM_CONNECTOR_POLL_HPD;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_drv.c:36:static const char *g_irqs_names_map[HIBMC_MAX_VECTORS] = { "hibmc-vblank", "hibmc-hpd" };
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_drv.c:320:							hibmc_dp_hpd_isr,
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/hibmc/hibmc_drm_drv.h:79:irqreturn_t hibmc_dp_hpd_isr(int irq, void *arg);
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:2748:				hw_hpd_gpio = <0x73>;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:3027:				hw_hpd_gpio = <0x73>;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:3065:			dp2hdmi,rtd2172@35 {
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:3072:				compatible = "dp2hdmi,rtd2172";
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:7148:		dp_hpd_gpio = <0x11b>;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:19801:				hpd_interrupt_to_close_ldo = <0x0a>;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:19819:				interrupt-names = "hpd0_falling";
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:19820:				hpd_debounce_wait_time = <0x00>;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:20065:				hpd_interrupt_to_close_ldo = <0x0a>;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:20084:				interrupt-names = "hpd1_falling";
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/w515-firmware.dts:20085:				hpd_debounce_wait_time = <0x00>;
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/fixups.d/09-desktop.dtsi:79:		// EC LDO rails that actually feed rtd2172/ps176
<ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/w515/dt/fixups.d/40-usb.dtsi.bak-usb2-only:31:// resets the combo PHY, killing the UEFI-established DP link to rtd2172. USB
<ROOT_MOUNT>/boot/config-6.18.54-w515:5234:# CONFIG_DRM_LOAD_EDID_FIRMWARE is not set
<ROOT_MOUNT>/boot/config-6.18.54-w515:5235:CONFIG_DRM_DISPLAY_DP_AUX_BUS=m
<ROOT_MOUNT>/boot/config-6.18.54-w515:5238:# CONFIG_DRM_DISPLAY_DP_AUX_CEC is not set
<ROOT_MOUNT>/boot/config-6.18.54-w515:5239:# CONFIG_DRM_DISPLAY_DP_AUX_CHARDEV is not set
<ROOT_MOUNT>/boot/config-6.18.54-w515:5416:CONFIG_DRM_AUX_HPD_BRIDGE=m
<ROOT_MOUNT>/boot/config-4.19.71-54-kr990:3655:# CONFIG_DRM_DP_AUX_CHARDEV is not set
<ROOT_MOUNT>/boot/config-4.19.71-54-kr990:3663:# CONFIG_DRM_LOAD_EDID_FIRMWARE is not set
<ROOT_MOUNT>/boot/config-4.19.71-54-kr990:3753:# CONFIG_FIRMWARE_EDID is not set
<ROOT_MOUNT>/boot/config-4.19.71-54-kr990:5677:CONFIG_DP_AUX_SWITCH=y
```

## 4. 当前 6.18 Linux kirin990-dss 驱动文件清单
```text
(未找到 <ROOT_MOUNT>/home/w515user/OpenCode_Project_1/linux-l410-6.18.54-l410.2/drivers/gpu/drm/hisilicon/kirin990-dss)
```

## 5. RTD2172 / 2-lane HBR2 离线补丁草案要点
- [ ] 梳理 RTD2172 上电 regulator/GPIO/I2C 复位时序（对照原厂 4.19 反汇编/文档与 2.6.74 记录）
- [ ] 确认 DP link rate/lane count、HBR2 vs HBR 训练状态机、EQ 参数与重试流程
- [ ] 核对 combo PHY/USB PHY 与 DP4 mux 配置不被后续 USB PHY init 重置（见 2.6.74）
- [ ] 准备仅离线保存的寄存器序列/时钟/复位补丁草案，不部署正式镜像

## 6. DP AUX EDID / HPD / 动态 modeset 离线补丁草案要点
- [ ] DP AUX 读写事务、EDID/DPCD 读取与解析状态机
- [ ] HPD 中断去抖、热插拔重训练、链路失败恢复
- [ ] DRM connector detect / modeset 动态分辨率切换、atomic check/commit
- [ ] 与当前 kirin990-dss CRTC/encoder/bridge 对接点

## 7. 验收与安全约束
- 仅生成离线文档与草案；不改 /boot/efi、不改正式 6.18.54 Image/DT，不写 golden，不触碰保留分区。
- 后续人工评审后才可在独立分支编译并冷启实测。
