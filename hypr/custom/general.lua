-- Your own changes. Loaded after the defaults in hyprland/general.lua; never overwritten.
-- force_zero_scaling = true: XWayland apps/games (Steam, Proton) render at the monitor's real
-- resolution instead of being upscaled. Do not set it to false.
hl.config({
    xwayland = {
        force_zero_scaling = true
    },
    cursor = {
        -- Don't warp/jump the mouse cursor back to the focused window on Alt+Tab or workspace switch.
        no_warps = true
    }
})
