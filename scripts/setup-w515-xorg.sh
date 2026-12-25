#!/bin/bash
CONF="/etc/X11/xorg.conf.d/10-modesetting.conf"
mkdir -p /etc/X11/xorg.conf.d

# Our kirin990 DRM (6.18) exposes a cardN-DP-1 connector: drive that card via
# kmsdev and without ShadowFB, so Xorg renders straight into the scanned fb.
KMS=""
for c in /sys/class/drm/card*-DP-1 /sys/class/drm/card*-HDMI-A-1; do
    [ -e "$c" ] || continue
    card=$(basename "$c")
    card="${card%-DP-1}"
    card="${card%-HDMI-A-1}"
    KMS="/dev/dri/$card"
done

if [ -n "$KMS" ]; then
    cat > "$CONF" <<EOF
Section "Device"
    Identifier "Kylin990-DRM"
    Driver "modesetting"
    Option "kmsdev" "$KMS"
    Option "AccelMethod" "glamor"
    Option "ShadowFB" "false"
    Option "Monitor-DP-1" "W515-DP"
EndSection

Section "Monitor"
    Identifier "W515-DP"
    HorizSync 30-100
    VertRefresh 50-75
    Option "PreferredMode" "1920x1080"
EndSection
EOF
elif [ -e /dev/dri/card1 ]; then
    printf "Section \"Device\"\n    Identifier \"W515-SimpleDRM\"\n    Driver \"modesetting\"\n    Option \"kmsdev\" \"/dev/dri/card1\"\n    Option \"ShadowFB\" \"true\"\nEndSection\n" > "$CONF"
else
    printf "Section \"Device\"\n    Identifier \"Kylin990-DRM\"\n    Driver \"modesetting\"\n    Option \"AccelMethod\" \"none\"\n    Option \"ShadowFB\" \"true\"\n    Option \"Monitor-DP-1\" \"W515-DP\"\nEndSection\n\nSection \"Monitor\"\n    Identifier \"W515-DP\"\n    HorizSync 30-100\n    VertRefresh 50-75\n    Option \"PreferredMode\" \"1920x1080\"\nEndSection\n" > "$CONF"
fi
