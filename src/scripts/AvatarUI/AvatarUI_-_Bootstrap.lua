
function avatarUI.start()

    if avatarUI.started then
        return
    end

    avatarUI.log("Starting framework...")

    ---------------------------------------------------
    -- 1. LOAD CONFIGURATION
    ---------------------------------------------------

    avatarUI.loadConfig()

    ---------------------------------------------------
    -- 2. INITIALISE THEME MANAGER
    ---------------------------------------------------

    avatarUI.initializeThemes()

    ---------------------------------------------------
    -- 3. RESTORE SELECTED THEME
    ---------------------------------------------------

    if avatarUI.loadStylesheet then

        avatarUI.loadStylesheet(
            avatarUI.config.theme or "default"
        )

    end

    ---------------------------------------------------
    -- 4. INITIALISE PANELS
    ---------------------------------------------------

    avatarUI.initializePanels()

    ---------------------------------------------------
    -- 5. RESTORE MODULE ASSIGNMENTS
    ---------------------------------------------------

    for panelName, panel in pairs(avatarUI.panels) do

        panel.modules = {}

        local savedPanel = avatarUI.config.panels[panelName]

        if savedPanel and savedPanel.modules then

            for key, value in pairs(savedPanel.modules) do

                if type(value) == "string" then
                    panel.modules[value] = true

                elseif type(key) == "string" and value == true then
                    panel.modules[key] = true
                end

            end

        end

    end

    ---------------------------------------------------
    -- 6. RESTORE MODULE ENABLED STATES
    ---------------------------------------------------

    avatarUI.config.modules = avatarUI.config.modules or {}

    for name, module in pairs(avatarUI.modules) do

        if avatarUI.config.modules[name] == true then
            avatarUI.enableModule(name)
        else
            module.enabled = false
        end

    end

    ---------------------------------------------------
    -- 7. APPLY LAYOUT
    ---------------------------------------------------

    avatarUI.applyLayout()

    if avatarUI.initializeUtilities then
        avatarUI.initializeUtilities()
    end

    ---------------------------------------------------
    -- 8. REFRESH ENABLED MODULES
    ---------------------------------------------------

    if avatarUI.refreshEnabledModules then
        avatarUI.refreshEnabledModules()
    end

    ---------------------------------------------------
    -- COMPLETE
    ---------------------------------------------------

    avatarUI.started = true

    avatarUI.log("Framework startup complete.")

end

avatarUI.start()
