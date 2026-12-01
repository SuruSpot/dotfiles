-- ============================================================
-- WINDOW RULES — Hyprland 0.56+ Lua syntax
-- ============================================================

-- pavucontrol (audio panel) → float
hl.window_rule({
    match = { class = "pavucontrol" },
    float = true,
})

-- nm-connection-editor (network) → float
hl.window_rule({
    match = { class = "nm-connection-editor" },
    float = true,
})

-- blueman (bluetooth) → float
hl.window_rule({
    match = { class = "blueman-manager" },
    float = true,
})

-- wlogout (power menu) → float
hl.window_rule({
    match = { class = "wlogout" },
    float = true,
})

-- Picture-in-Picture → float + pin on top
hl.window_rule({
    match = { title = "Picture-in-Picture" },
    float = true,
    pin = true,
})

-- Translucent toggle rule (active, inactive, and fullscreen stay 0.80)
hl.window_rule({
    name = "translucent-window",
    match = { tag = "translucent" },
    opacity = "0.80 0.80 0.80",
})

