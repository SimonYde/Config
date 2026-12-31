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

local primary_monitor = 'DP-1'
local auxiliary_monitor = 'HDMI-A-1'

hl.env('AUX_DISPLAY', auxiliary_monitor)

for i = 1, 8 do
    hl.workspace_rule({ workspace = tostring(i), monitor = primary_monitor })
end

hl.workspace_rule({ workspace = '9', monitor = auxiliary_monitor })
hl.workspace_rule({ workspace = '10', monitor = auxiliary_monitor })
