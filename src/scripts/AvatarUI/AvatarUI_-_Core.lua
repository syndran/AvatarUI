
-----------------------------------------------------------
-- AVATARUI FRAMEWORK
-- Core initialisation
-----------------------------------------------------------

avatarUI = avatarUI or {}

avatarUI.version = "0.1.0"

-----------------------------------------------------------
-- FRAMEWORK DATA
-----------------------------------------------------------

avatarUI.modules = avatarUI.modules or {}

avatarUI.panels = avatarUI.panels or {}

avatarUI.widgets = avatarUI.widgets or {}

avatarUI.styledWidgets = avatarUI.styledWidgets or {}

avatarUI.styles = avatarUI.styles or {}

avatarUI.gmcpHandlers = avatarUI.gmcpHandlers or {}

-----------------------------------------------------------
-- CONFIGURATION
-----------------------------------------------------------

avatarUI.config = avatarUI.config or {}

-----------------------------------------------------------
-- DEBUG OUTPUT
-----------------------------------------------------------

function avatarUI.log(message)

    if avatarUI.config.debug then
        cecho("\n<gold>[AvatarUI] " .. tostring(message))
    end

end

function avatarUI.setDebugLogging(enabled)

    avatarUI.config = avatarUI.config or {}
    avatarUI.config.debug = enabled == true

    if avatarUI.saveConfig then
        avatarUI.saveConfig()
    end

    cecho(
        "\n<gold>[AvatarUI] Debug logging "
        .. (avatarUI.config.debug and "enabled." or "disabled.")
    )

    return avatarUI.config.debug

end

function avatarUI.toggleDebugLogging()

    return avatarUI.setDebugLogging(
        not (avatarUI.config and avatarUI.config.debug == true)
    )

end

-----------------------------------------------------------
-- FRAMEWORK INITIALISATION
-----------------------------------------------------------

function avatarUI.initialize()

    avatarUI.log("Initialising framework...")

    avatarUI.log("Version " .. avatarUI.version)

    avatarUI.log("Core initialised.")

end


-----------------------------------------------------------
-- AVATARUI WIDGET ORDER
-----------------------------------------------------------

function avatarUI.lowerPanelBackgrounds()
    for _, panel in pairs(avatarUI.panels) do
        if panel.container then
            panel.container:lower()
        end
    end
end




-----------------------------------------------------------
-- START FRAMEWORK
-----------------------------------------------------------

avatarUI.initialize()
