-- Your own changes. Loaded after the defaults in hyprland/env.lua; never overwritten.

-- Vietnamese typing (fcitx5 + Unikey): XWayland and Qt apps find the input method through these.
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("QT_IM_MODULES", "wayland;fcitx")
