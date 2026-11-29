
avatarUI.configFile = getMudletHomeDir() .. "/avatarui_config.lua"

function avatarUI.getDefaultConfig()
    return {
        debug = true,
        theme = "default",
        typography = {
            fontFamily = "Arial",

            sizes = {
                title = 18,
                heading = 14,
                normal = 11,
                small = 9
            }
        },
        moduleData = {},
        panels = {
            left = {
                enabled = true,
                width = 210,
                modules = {}
            },
            right = {
                enabled = true,
                width = 225,
                modules = {}
            },
            top = {
                enabled = false,
                height = 90,
                modules = {}
            },
            bottom = {
                enabled = false,
                height = 90,
                modules = {}
            }
        }
    }
end

function avatarUI.saveConfig()

    avatarUI.config = avatarUI.config or {}

    avatarUI.config.moduleData = avatarUI.config.moduleData or {}

    -- Modules own the shape and meaning of their persisted data. The
    -- persistence manager only stores each module's returned table by name.
    for name, module in pairs(avatarUI.modules or {}) do
        if type(module.saveConfig) == "function" then
            local success, data = pcall(module.saveConfig, module)

            if success and type(data) == "table" then
                avatarUI.config.moduleData[name] = data
            elseif not success then
                avatarUI.log("Module config save failed (" .. name .. "): " .. tostring(data))
            end
        end
    end

    ---------------------------------------------------
    -- TYPOGRAPHY
    ---------------------------------------------------

    if avatarUI.typography then

        avatarUI.config.typography = {
            fontFamily = avatarUI.typography.fontFamily,

            sizes = {
                title = avatarUI.typography.sizes.title,
                heading = avatarUI.typography.sizes.heading,
                normal = avatarUI.typography.sizes.normal,
                small = avatarUI.typography.sizes.small
            }
        }

    end

    ---------------------------------------------------
    -- PANELS
    ---------------------------------------------------

    avatarUI.config.panels = avatarUI.config.panels or {}

    if avatarUI.panels then

        for name, panel in pairs(avatarUI.panels) do

            local savedPanel = {
                enabled = panel.enabled,
                modules = {}
            }

            if name == "left" or name == "right" then
                savedPanel.width = panel.width
            else
                savedPanel.height = panel.height
            end

            savedPanel.orientation = panel.orientation

            -- Convert runtime module map into saved array.
            for moduleName, enabled in pairs(panel.modules or {}) do

                if enabled then
                    table.insert(savedPanel.modules, moduleName)
                end

            end

            table.sort(savedPanel.modules)

            avatarUI.config.panels[name] = savedPanel

        end

    end
    ---------------------------------------------------
    -- THEME
    ---------------------------------------------------
    
    avatarUI.config.theme = avatarUI.currentTheme or "default"
    ---------------------------------------------------
    -- SAVE FILE
    ---------------------------------------------------

    local success, err = pcall(function()
        table.save(avatarUI.configFile, avatarUI.config)
    end)

    if not success then
        avatarUI.log("Config save failed: " .. tostring(err))
        return false
    end

    avatarUI.log("Configuration saved.")

    return true

end




function avatarUI.loadConfig()

    local config = avatarUI.getDefaultConfig()

    local file = io.open(avatarUI.configFile, "r")

    if file then
        file:close()

        local loaded = {}

        local success, err = pcall(function()
            table.load(avatarUI.configFile, loaded)
        end)

        if success then

            if loaded.modules then
                config.modules = loaded.modules
            end

            if type(loaded.moduleData) == "table" then
                config.moduleData = loaded.moduleData
            end

            ---------------------------------------------------
            -- PANELS
            ---------------------------------------------------

            if type(loaded.panels) == "table" then

                for name, savedPanel in pairs(loaded.panels) do

                    if type(savedPanel) == "table"
                        and config.panels[name] then

                        for key, value in pairs(savedPanel) do
                            config.panels[name][key] = value
                        end

                    end

                end

            end

            ---------------------------------------------------
            -- DEBUG
            ---------------------------------------------------

            if loaded.debug ~= nil then
                config.debug = loaded.debug
            end

            ---------------------------------------------------
            -- TYPOGRAPHY
            ---------------------------------------------------

            if type(loaded.typography) == "table" then

                local saved = loaded.typography

                if type(saved.fontFamily) == "string"
                    and saved.fontFamily ~= "" then

                    config.typography.fontFamily =
                        saved.fontFamily

                end

                if type(saved.sizes) == "table" then

                    for role, defaultSize in pairs(
                        config.typography.sizes
                    ) do

                        local value = tonumber(saved.sizes[role])

                        if value and value >= 6 and value <= 36 then
                            config.typography.sizes[role] = value
                        end

                    end

                end

            end
            ---------------------------------------------------
            -- THEME
            ---------------------------------------------------

            if type(loaded.theme) == "string"
                and loaded.theme ~= "" then

                config.theme = loaded.theme

            end

            avatarUI.log("Saved configuration loaded.")

        else

            avatarUI.log(
                "Configuration load failed: " .. tostring(err)
            )

        end

    else

        avatarUI.log("No saved configuration. Using defaults.")

    end

    ---------------------------------------------------
    -- ENSURE PANEL DEFAULTS
    ---------------------------------------------------

    local defaults = avatarUI.getDefaultConfig()

    config.panels = config.panels or {}

    for name, panel in pairs(defaults.panels) do

        config.panels[name] = config.panels[name] or {}

        for key, value in pairs(panel) do

            if config.panels[name][key] == nil then
                config.panels[name][key] = value
            end

        end

        config.panels[name].modules =
            config.panels[name].modules or {}

    end

    ---------------------------------------------------
    -- RESTORE RUNTIME SETTINGS
    ---------------------------------------------------

    avatarUI.typography = config.typography
    avatarUI.currentTheme = config.theme or "default"

    avatarUI.config = config

    -- Give each registered module its saved data (or nil) after the generic
    -- config has been restored and before Bootstrap enables modules.
    for name, module in pairs(avatarUI.modules or {}) do
        if type(module.loadConfig) == "function" then
            local saved = config.moduleData[name]
            local success, err = pcall(module.loadConfig, module, saved)

            if not success then
                avatarUI.log("Module config load failed (" .. name .. "): " .. tostring(err))
            end
        end
    end

    avatarUI.log(
        "Configuration restored. Theme: " ..
        avatarUI.currentTheme
    )

    return true

end



avatarUI.log("Persistence manager initialised.")
