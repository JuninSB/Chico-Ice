hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.env("QT_QPA_PLATFORMTHEME", "kde")

hl.config({
    general = { layout = "dwindle", gaps_in = 5, gaps_out = 9, border_size = 2, col = { active_border = "rgba(ffffffff)" } },
    input = { kb_layout = "br", kb_model = "abnt2", follow_mouse = 1 },
    decoration = {
        rounding = 12,
        blur = { enabled = true, size = 5, passes = 1, new_optimizations = true }
    },
    misc = { disable_hyprland_logo = true, force_default_wallpaper = 0 }
})

hl.curve("iceSpring", { type = "spring", mass = 1, stiffness = 270, damping = 21 })
hl.curve("iceSweep", { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
hl.curve("iceExit", { type = "bezier", points = { {0.4, 0}, {1, 1} } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.2, spring = "iceSpring", style = "popin 79%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.1, bezier = "iceExit", style = "popin 84%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.8, spring = "iceSpring" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.8, bezier = "iceSweep", style = "slidefade 34%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.4, bezier = "iceSweep", style = "slidefadevert 32%" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.8, bezier = "iceSweep", style = "popin 92%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.8, bezier = "iceExit", style = "fade" })
hl.animation({ leaf = "border", enabled = true, speed = 3.0, bezier = "iceSweep" })

hl.layer_rule({
    match = { namespace = "arch-ice-(top|dock)" },
    blur = true,
    no_anim = true,
    ignore_alpha = 0.13
})

hl.layer_rule({
    match = { namespace = "arch-ice-(top-trigger|dock-trigger|menu|overview|idle)" },
    no_anim = true
})

hl.on("hyprland.start", function()
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    hl.exec_cmd("/usr/lib/pam_kwallet_init")
    hl.exec_cmd("caelestia shell -d")
    hl.exec_cmd("canberra-gtk-play -f /usr/share/sounds/ocean/stereo/desktop-login.oga")
end)

hl.bind("SUPER + Space", hl.dsp.exec_cmd("qs -c caelestia ipc call iceMenu toggle"))
hl.bind("ALT + Space", hl.dsp.exec_cmd("krunner"))
hl.bind("SUPER + ALT + Home", hl.dsp.exec_cmd("konsole --separate --fullscreen --hide-menubar --hide-tabbar --hide-toolbars -e @HOME@/.local/bin/ice-matrix"))
hl.bind("SUPER + ALT + P", hl.dsp.exec_cmd("@HOME@/.local/bin/ice-opacity"))
hl.bind("SUPER + ALT + L", hl.dsp.global("caelestia:iceOrbit"))
hl.bind("SUPER + G", hl.dsp.global("caelestia:iceOverview"))
hl.bind("SUPER + SHIFT + I", hl.dsp.exec_cmd("caelestia shell iceIdle start"))
hl.bind("SUPER + L", hl.dsp.global("caelestia:lock"))
hl.bind("SUPER + Return", hl.dsp.exec_cmd("konsole --profile Arch-Ice"))
hl.bind("SUPER + E", hl.dsp.exec_cmd("dolphin"))
hl.bind("SUPER + B", hl.dsp.exec_cmd("xdg-open about:blank"))
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + left", hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + up", hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + down", hl.dsp.focus({ direction = "down" }))
for i = 1, 9 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = tostring(i) }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = tostring(i) }))
end
hl.bind("SUPER + SHIFT + E", hl.dsp.global("caelestia:session"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))

-- Animate only during the short focus cue.
local cueTimer
local function finishCue()
    hl.animation({ leaf = "borderangle", enabled = false })
    hl.config({ general = { col = { active_border = "rgba(ffffffff)" } } })
    cueTimer = nil
end
hl.on("window.active", function()
    if cueTimer then
        cueTimer:set_enabled(false)
    else
        hl.config({ general = { col = { active_border = {
            colors = { "rgba(ffffffff)", "rgba(68cbffff)", "rgba(ffffffff)", "rgba(9de3ffff)" }, angle = 45
        } } } })
        hl.animation({ leaf = "borderangle", enabled = true, speed = 9, bezier = "linear", style = "loop" })
    end
    cueTimer = hl.timer(finishCue, { timeout = 3500, type = "oneshot" })
end)

hl.bind("SUPER + M", hl.dsp.global("caelestia:iceMediaMenu"))

hl.bind("SUPER + F10", hl.dsp.global("caelestia:iceMediaPrev"))

hl.bind("SUPER + F11", hl.dsp.global("caelestia:iceMediaPlay"))

hl.bind("SUPER + F12", hl.dsp.global("caelestia:iceMediaNext"))

hl.bind("SUPER + SHIFT + Return", hl.dsp.exec_cmd("kitty"))

hl.bind("SUPER + ALT + W", hl.dsp.global("caelestia:iceWaves"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("@HOME@/.local/bin/ice-wallpaper"))
