hl.monitor({
    output = 'desc:ASUSTek COMPUTER INC PG32UCDP T7LMQS097722',
    mode = '3840x2160@240',
    -- position = '0x0',
    scale = 1,
    vrr = 3,

    supports_wide_color = 1,
    supports_hdr = 0,
    cm = "hdr",
    bitdepth = 10,
    sdrbrightness = 0.95,
    sdrsaturation = 1.0,
    sdr_max_luminance = 450,
})
hl.env('AUX_DISPLAY', 'HDMI-A-1')

hl.workspace_rule({ workspace = '1', monitor = 'DP-1' })
hl.workspace_rule({ workspace = '2', monitor = 'DP-1' })
hl.workspace_rule({ workspace = '3', monitor = 'DP-1' })
hl.workspace_rule({ workspace = '4', monitor = 'DP-1' })
hl.workspace_rule({ workspace = '5', monitor = 'DP-1' })
hl.workspace_rule({ workspace = '6', monitor = 'DP-1' })
hl.workspace_rule({ workspace = '7', monitor = 'DP-1' })
hl.workspace_rule({ workspace = '8', monitor = 'DP-1' })

hl.workspace_rule({ workspace = '9', monitor = 'HDMI-A-1' })
hl.workspace_rule({ workspace = '10', monitor = 'HDMI-A-1' })
