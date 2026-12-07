workspaceCount = 10
-- Workspace Routing
local workspaceRoutes = {
    ["web"] = {
        ["Qutebrowser"] = "org.qutebrowser.qutebrowser"
    },
    ["chat"] = {
        ["Discord"] = "WebCord"
    },
    ["notes"] = {
        ["Chatbox"] = "xyz.chatboxapp.app",
        ["Obsidian"] = "md.obsidian.Obsidian",
        ["Open WebUI"] = "open-webui"
    },
    ["games"] = {
        ["PrismLauncher"] = "org.prismlauncher.PrismLauncher",
        ["Steam"] = "steam",
        ["Vita3k"] = "vita3k",
        ["Minecraft"] = "Minecraft.*",
        ["Moonlight"] = "com.moonlight_stream.Moonlight"
    },
    ["video"] = {
        ["Firefox"] = "firefox",
        ["MPV"] = "mpv"
    }
}
-- Workspace setup
function setupWorkspaces(monitors, workspaces)
    local persisted = {}
    local monitorWorkspaces = {}
    for i, workspace in pairs(workspaces) do
        local targetMonitor = monitors[workspace.monitor or 1]
        if monitorWorkspaces[targetMonitor.output] == nil then
            monitorWorkspaces[targetMonitor.output] = 10 * ((workspace.monitor or 1) - 1) + 1
        end
        local id = monitorWorkspaces[targetMonitor.output]
        monitorWorkspaces[targetMonitor.output] = monitorWorkspaces[targetMonitor.output] + 1
        local layoutOpts = {}
        if ((targetMonitor.transform or 0) % 2 == 1) then
            if (workspace.layout == "scrolling") then
                layoutOpts["direction"] = "down"
            else
                layoutOpts["orientation"] = "top"
            end
        end
        hl.workspace_rule({
            workspace = id,
            default_name = workspace.name,
            persistent = workspace.persistent,
            monitor = targetMonitor.output,
            layout = workspace.layout,
            layout_opts = layoutOpts
        })
        if (workspace.column_width) then
            -- layout_opts only supports `direction` for scrolling, so set the starting width per window
            hl.window_rule({
                name = "scrolling.column-width override: " .. workspace.name,
                match = { workspace = tostring(id) },
                scrolling_width = workspace.column_width
            })
        end
        if (workspace.persistent) then
            table.insert(persisted, id)
        end
        if workspaceRoutes[workspace.name] then
            for name, class in pairs(workspaceRoutes[workspace.name]) do
                hl.window_rule({
                    name = name .. "->" .. workspace.name,
                    match = { class = class },
                    workspace = id
                })
            end
        end
    end

    hl.on("hyprland.start", function ()
        -- Pre-populate all peristent workspaces
        for i, workspace in pairs(persisted) do
            hl.dispatch(hl.dsp.focus({ workspace = workspace }))
        end
        -- Start with the first workspace open
        for i, monitor in pairs(monitors) do
            local id = (10 * (i-1) + 1)
            -- This isn't working for a second monitor, IDK why?
            hl.dispatch(hl.dsp.focus({ workspace = id }))
        end
        -- Always focus first monitor
        hl.dispatch(hl.dsp.focus({ workspace = "1" }))
    end)
end
