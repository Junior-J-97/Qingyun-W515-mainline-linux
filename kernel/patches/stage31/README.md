# Stage31 display patches

- `0001-drm-kirin990-stage31-software-scaler.patch`: Stage31 software scaler for
  logical modes (1600x900, 1366x768, 1280x720, 1024x768) on a fixed 1080p raster.
- `0002-drm-kirin990-stage31-rc2-skip-link-train.patch`: Stage31-RC2 DPTX fix;
  sets `skip_link_train = true` so logical mode changes never reprogram the
  UEFI-initialized fixed 1080p DPTX video timing.

Apply in order after `../stage30/stage30_rgb_fix.patch`.
