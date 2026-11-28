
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
