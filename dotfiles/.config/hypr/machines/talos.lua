hl.monitor({
    output = 'desc:ASUSTek COMPUTER INC PG32UCDP T7LMQS097722',
    mode = '3840x2160@120',
    -- position = '0x0',
    scale = 1,
    vrr = 3,

    supports_wide_color = 1,
    supports_hdr = 0,
    bitdepth = 10,

    -- sdr_min_luminance =
    sdrbrightness = 1.2,
    sdrsaturation = 0.98,
})
hl.env('AUX_DISPLAY', 'eDP-1')

hl.workspace_rule({ workspace = '1', monitor = 'DP-4' })
hl.workspace_rule({ workspace = '2', monitor = 'DP-4' })
hl.workspace_rule({ workspace = '3', monitor = 'DP-4' })
hl.workspace_rule({ workspace = '4', monitor = 'DP-4' })
hl.workspace_rule({ workspace = '5', monitor = 'DP-4' })
hl.workspace_rule({ workspace = '6', monitor = 'DP-4' })

hl.workspace_rule({ workspace = '7', monitor = 'eDP-1' })
hl.workspace_rule({ workspace = '8', monitor = 'eDP-1' })
hl.workspace_rule({ workspace = '9', monitor = 'eDP-1' })
hl.workspace_rule({ workspace = '10', monitor = 'eDP-1' })
