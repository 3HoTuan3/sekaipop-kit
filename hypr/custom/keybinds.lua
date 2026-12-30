local BIN = os.getenv("HOME") .. "/.local/bin/"  -- Hyprland does not have it in PATH

hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Shell (more): Edit user keybinds"} )

-- Super+B: show/hide the bar
hl.bind("SUPER + B", hl.dsp.exec_cmd(QS_IPC .. "bar toggle"), { description = "Shell: Toggle bar" })

-- Desktop presets + their icon sets (~/.local/bin/sekai-preset)
hl.bind("SUPER + F1", hl.dsp.exec_cmd(BIN .. "sekai-preset do"),  { description = "Shell: Preset red" })
hl.bind("SUPER + F2", hl.dsp.exec_cmd(BIN .. "sekai-preset den"), { description = "Shell: Preset black" })
hl.bind("SUPER + F4", hl.dsp.exec_cmd(BIN .. "sekai-preset goc"), { description = "Shell: Preset original" })
hl.bind("SUPER + F7", hl.dsp.exec_cmd(BIN .. "sekai-preset canh2d"), { description = "Shell: Preset 2D scenery" })
hl.bind("SUPER + F8", hl.dsp.exec_cmd(BIN .. "sekai-preset min"),   { description = "Shell: Preset clean minimal" })
hl.bind("SUPER + F9", hl.dsp.exec_cmd(BIN .. "sekai-preset random"), { description = "Shell: Preset random" })
hl.bind("SUPER + F12", hl.dsp.exec_cmd(BIN .. "sekai-phone-toggle"), { description = "Shell: Phone 2D / 2.5D" })
pcall(hl.unbind, "SUPER + T")
hl.bind("SUPER + T", hl.dsp.exec_cmd(BIN .. "sekai-preset-menu"), { description = "Shell: Preset menu" })
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(terminal), { description = "Apps (more): Terminal" })

-- Alt+Tab (Windows style, all workspaces). The popup is ~/.config/quickshell/alttab
-- (its own small Quickshell, started at login). Hyprland holds the keys: while Alt is held
-- we sit in the "alttab" submap; Tab / Shift+Tab move, letting go of Alt jumps there.
local SW = "qs -c alttab ipc call sw "
local function sw(cmd) hl.dispatch(hl.dsp.exec_cmd(SW .. cmd)) end
hl.define_submap("alttab", function()
    hl.bind("ALT + Tab", function() sw("next") end)
    hl.bind("ALT + SHIFT + Tab", function() sw("prev") end)
    hl.bind("ALT + Escape", function() sw("cancel"); hl.dispatch(hl.dsp.submap("reset")) end)
    hl.bind("Escape", function() sw("cancel"); hl.dispatch(hl.dsp.submap("reset")) end)
end)
-- Letting go of Alt = jump. These live OUTSIDE the submap: Alt goes down before the submap
-- begins, so a release bind inside it is never matched. transparent: the Tab bind must not
-- shadow them. The submap check runs inside Hyprland, so even a very fast tap is caught.
local function done()
    if hl.get_current_submap() ~= "alttab" then return end
    sw("accept"); hl.dispatch(hl.dsp.submap("reset"))
end
for _, key in ipairs({ "Alt_L", "Alt_R" }) do
    hl.bind(key, done, { release = true, ignore_mods = true, non_consuming = true,
        transparent = true, submap_universal = true })
end
hl.bind("ALT + Tab", function() sw("next"); hl.dispatch(hl.dsp.submap("alttab")) end,
    { description = "Windows: Switch window (hold Alt, like Windows)" })
hl.bind("ALT + SHIFT + Tab", function() sw("prev"); hl.dispatch(hl.dsp.submap("alttab")) end,
    { description = "Windows: Switch window backwards" })

-- Focus workspace on the currently focused monitor (swaps if already shown on another monitor)
for i = 1, 10 do
    local key = "SUPER + " .. (i % 10)
    pcall(hl.unbind, key)
    hl.bind(key, function()
        hl.dispatch(hl.dsp.focus({ workspace = i, on_current_monitor = true }))
    end, { description = "Workspaces: Focus workspace # (1-10) on current monitor" })
end

-- Super+Q: close the window only (background services / tray keep running).
-- Exception: Steam games and Discord are terminated completely.
pcall(hl.unbind, "SUPER + Q")
hl.bind("SUPER + Q", hl.dsp.exec_cmd(BIN .. "hypr-kill-active-proc --smart"),
    { description = "Windows: Close window (Steam games, Discord: quit completely)" })
-- Super+Shift+Q: terminate the active window's whole process tree, whatever it is
hl.bind("SUPER + SHIFT + Q", hl.dsp.exec_cmd(BIN .. "hypr-kill-active-proc"),
    { description = "Windows: Terminate active window process" })

-- Super tap no longer opens the shell's Apps screen: in games its release fired after combos like
-- Super+Shift+S and left a dimmed, input-grabbing overlay until Super was pressed again.
pcall(hl.unbind, "SUPER + SUPER_L")
pcall(hl.unbind, "SUPER + SUPER_R")

-- Swap Super+A and Super+D
pcall(hl.unbind, "SUPER + A")
pcall(hl.unbind, "SUPER + D")
hl.bind("SUPER + A", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),
    { description = "Windows: Maximize" })
hl.bind("SUPER + D", hl.dsp.exec_cmd(QS_IPC .. "launcherphone toggle"),
    { description = "Shell: Toggle apps" })
