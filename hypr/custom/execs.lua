-- Loaded after the defaults in hyprland/execs.lua.
local BIN = os.getenv("HOME") .. "/.local/bin/"

-- A random preset at every login. Delete this line to keep the one you picked.
hl.on("hyprland.start", function() hl.exec_cmd(BIN .. "sekai-preset --auto") end)
hl.on("hyprland.start", function() hl.exec_cmd("env QT_QPA_PLATFORMTHEME=gtk3 qs -c alttab -d") end)
