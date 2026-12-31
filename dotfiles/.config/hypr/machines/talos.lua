hl.monitor({
    output = 'desc:ASUSTek COMPUTER INC PG32UCDP T7LMQS097722',
    mode = '3840x2160@120',
    -- position = '0x0',
    scale = 1,
    vrr = 3,

    supports_wide_color = 1,
    supports_hdr = 0,
    bitdepth = 10,

    sdrbrightness = 1.0,
    sdrsaturation = 1.0,
    sdr_max_luminance = 250,
})
hl.env('AUX_DISPLAY', 'eDP-1')

local internal_monitor = 'eDP-1'
local external_description = 'ASUSTek COMPUTER INC PG32UCDP T7LMQS097722'
local external_monitor = 'desc:' .. external_description
local external_workspaces = { '1', '2', '3', '4', '5', '6' }
local internal_workspaces = { '7', '8', '9', '10' }

-- Select the external display by EDID description so it works regardless of which
-- connector (DP-*, HDMI-A-*, ...) it is plugged into.
for _, workspace in ipairs(external_workspaces) do
    hl.workspace_rule({ workspace = workspace, monitor = external_monitor })
end

for _, workspace in ipairs(internal_workspaces) do
    hl.workspace_rule({ workspace = workspace, monitor = internal_monitor })
end

local function arrange_external_workspaces()
    local external
    for _, monitor in ipairs(hl.get_monitors()) do
        if monitor.description == external_description then
            external = monitor
            break
        end
    end
    if not external then return end

    -- Workspace rules only place newly created workspaces; move existing ones
    -- when the external monitor (re)connects.
    for _, workspace in ipairs(external_workspaces) do
        local existing = hl.get_workspace(workspace)
        if existing and existing.monitor and existing.monitor.name ~= external.name then
            hl.dispatch(hl.dsp.workspace.move({ workspace = workspace, monitor = external.name }))
        end
    end
end

hl.on('monitor.added', arrange_external_workspaces)
hl.on('config.reloaded', arrange_external_workspaces)
