hl.on('hyprland.start', function()
    hl.exec_cmd('uwsm-app -- ferdium')
    hl.exec_cmd('uwsm-app -- obsidian')
    hl.exec_cmd('uwsm-app -- dcal')
    hl.exec_cmd('hyprland-lid apply')
end)

-- Keep the internal display state in sync if monitors are hotplugged while the lid is closed.
hl.on('monitor.added', function() hl.exec_cmd('hyprland-lid apply') end)

hl.on('monitor.removed', function() hl.exec_cmd('hyprland-lid apply') end)
