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

-- Maximize button in Chromium / Electron apps (Brave, Antigravity...): Hyprland always tells
-- Wayland apps "you are maximized", so after one click the app thinks there is nothing left
-- to ask for and the button goes dead. After every maximize change, report "fullscreen" for a
-- moment and then take it back: the app re-reads its state and the next click works.
local nudging = {}
hl.on("window.fullscreen", function(w)
    if not w or nudging[w.address] or w.fullscreen == 2 or w.fullscreen_client == 2 then return end
    local address, mode = w.address, w.fullscreen
    local function client(value)
        hl.dispatch(hl.dsp.window.fullscreen_state({ internal = mode, client = value,
            action = "set", window = "address:" .. address }))
    end
    nudging[address] = true
    hl.timer(function()
        client(2)
        hl.timer(function()
            client(mode)
            nudging[address] = nil
        end, { timeout = 80, type = "oneshot" })
    end, { timeout = 80, type = "oneshot" })
end)
