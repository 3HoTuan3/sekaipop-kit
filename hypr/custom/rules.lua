-- Your own changes. Loaded after the defaults in hyprland/rules.lua; never overwritten.

-- Apps that always open on their own workspace (the bar / overview then show that number).
-- Browsers -> 2
hl.window_rule({ match = { class = "^(app\\.zen_browser\\.zen|zen|firefox|[Cc]hromium|google-chrome|brave-browser)$" }, workspace = "2" })
-- Steam client (and Heroic) -> 4
hl.window_rule({ match = { class = "^([Ss]team|heroic)$" }, workspace = "4" })
-- Games -> 5: Steam/Proton games (steam_app_<id>), gamescope, Wine/Heroic games (*.exe)
hl.window_rule({ match = { class = "^(steam_app_[0-9]+|gamescope|.*\\.exe)$" }, workspace = "5" })
hl.window_rule({ match = { class = "^(steam_app_[0-9]+|gamescope|.*\\.exe)$" }, content = "game" })
-- Keep screen awake while playing with a controller (gamepad input doesn't reset Wayland idle timer)
hl.window_rule({ match = { class = "^(steam_app_[0-9]+|steam_proton|gamescope|.*\\.exe)$" }, idle_inhibit = "focus" })
hl.window_rule({ match = { fullscreen = true }, idle_inhibit = "fullscreen" })
-- Discord -> 7, Strawberry -> 9
hl.window_rule({ match = { class = "^(discord|vesktop)$" }, workspace = "7" })
hl.window_rule({ match = { class = "^(strawberry)$" }, workspace = "9" })

-- Glass for the shell's "Smooth" style: blur behind its translucent panels. The other
-- styles are opaque, so this changes nothing for them.
hl.layer_rule({ match = { namespace = "^(quickshell|sekaipop-dock|sekaipop-quickpanel|sekaipop-smooth)$" }, blur = true, blur_popups = true, ignore_alpha = 0.5 })
