
-----------------------------------------------------------
-- AVATARUI PANEL MANAGER
-----------------------------------------------------------

avatarUI = avatarUI or {}

avatarUI.panels = avatarUI.panels or {}

-----------------------------------------------------------
-- CREATE PANEL CONTAINER
-----------------------------------------------------------

function avatarUI.createPanelContainer(name)

    local panel = avatarUI.panels[name]

    if not panel then
        return false
    end

    if panel.container then
        return true
    end

    local container = Geyser.Label:new({
        name = "avatarui_panel_" .. name,
        x = 0,
        y = 0,
        width = 1,
        height = 1
    })

    panel.container = container

    avatarUI.setWidgetStyle(container, "panel")

    container:hide()
    container:lower()
    avatarUI.log("Created panel background: " .. name)

    return true

end

-----------------------------------------------------------
-- UPDATE PANEL CONTAINER GEOMETRY
-----------------------------------------------------------

function avatarUI.updatePanelContainer(name)

    local panel = avatarUI.panels[name]

    if not panel or not panel.container then
        return false
    end

    if not panel.enabled then
        panel.container:hide()
        return true
    end

    local layout = avatarUI.layout

    if not layout or not layout.panels then
        panel.container:hide()
        return false
    end

    local rect = layout.panels[name]

    if not rect or rect.width <= 0 or rect.height <= 0 then
        panel.container:hide()
        return false
    end

    panel.container:move(rect.x, rect.y)
    panel.container:resize(rect.width, rect.height)
    panel.container:show()

    return true

end
-----------------------------------------------------------
-- REFRESH ALL PANEL CONTAINERS
-----------------------------------------------------------

function avatarUI.refreshPanelContainers()

    local count = 0

    for name in pairs(avatarUI.panels) do

        if avatarUI.updatePanelContainer(name) then
            count = count + 1
        end

    end

    avatarUI.log("Refreshed " .. count .. " panel backgrounds.")

    return count

end

-----------------------------------------------------------
-- PANEL DEFINITIONS
-----------------------------------------------------------

function avatarUI.registerPanel(name, config)

    if not name or not config then
        avatarUI.log("Cannot register panel: invalid arguments.")
        return false
    end

    if avatarUI.panels[name] then
        avatarUI.log("Panel already registered: " .. name)
        return false
    end

    avatarUI.panels[name] = {
        name = name,
        enabled = config.enabled ~= false,
        width = config.width,
        height = config.height,
        orientation = config.orientation or "vertical",
        modules = {},
        container = nil
    }

    avatarUI.log("Registered panel: " .. name)

    return true

end

-----------------------------------------------------------
-- INITIALISE PANELS
-----------------------------------------------------------

function avatarUI.initializePanels()

    avatarUI.log("Initialising panels...")

    avatarUI.config.panels = avatarUI.config.panels or {}

    for name, config in pairs(avatarUI.config.panels) do

        if not avatarUI.panels[name] then
            avatarUI.registerPanel(name, config)
        end

    end

    for panelName, panel in pairs(avatarUI.panels) do

        local saved = avatarUI.config.panels[panelName]

        if saved then

            panel.enabled = saved.enabled ~= false
            panel.width = saved.width or panel.width
            panel.height = saved.height or panel.height
            panel.orientation = saved.orientation or panel.orientation

            panel.modules = {}

            if saved.modules then
                for _, moduleName in ipairs(saved.modules) do
                    panel.modules[moduleName] = true
                end
            end

        end

        avatarUI.createPanelContainer(panelName)

    end

    avatarUI.log("Panel initialisation complete.")

end

-----------------------------------------------------------
-- ENABLE PANEL
-----------------------------------------------------------

function avatarUI.enablePanel(name)

    local panel = avatarUI.panels[name]

    if not panel then
        avatarUI.log("Cannot enable unknown panel: " .. tostring(name))
        return false
    end

    panel.enabled = true

    avatarUI.updatePanelContainer(name)

    avatarUI.saveConfig()

    avatarUI.log("Enabled panel: " .. name)

    return true

end

-----------------------------------------------------------
-- DISABLE PANEL
-----------------------------------------------------------

function avatarUI.disablePanel(name)

    local panel = avatarUI.panels[name]

    if not panel then
        avatarUI.log("Cannot disable unknown panel: " .. tostring(name))
        return false
    end

    panel.enabled = false

    if panel.container then
        panel.container:hide()
    end

    avatarUI.saveConfig()

    avatarUI.log("Disabled panel: " .. name)

    return true

end

-----------------------------------------------------------
-- SET PANEL DIMENSIONS
-----------------------------------------------------------

function avatarUI.setPanelSize(name, size)

    local panel = avatarUI.panels[name]

    if not panel then
        avatarUI.log("Cannot resize unknown panel: " .. tostring(name))
        return false
    end

    if type(size) ~= "number" or size <= 0 then
        avatarUI.log("Invalid panel size: " .. tostring(size))
        return false
    end

    if name == "left" or name == "right" then
        panel.width = size
    else
        panel.height = size
    end

    avatarUI.saveConfig()

    avatarUI.log("Updated " .. name .. " panel size: " .. size)

    return true

end

-----------------------------------------------------------
-- SET PANEL ORIENTATION
-----------------------------------------------------------

function avatarUI.setPanelOrientation(name, orientation)

    local panel = avatarUI.panels[name]

    if not panel then
        avatarUI.log("Cannot configure unknown panel: " .. tostring(name))
        return false
    end

    if orientation ~= "vertical"
        and orientation ~= "horizontal"
        and orientation ~= "grid" then

        avatarUI.log("Invalid panel orientation: " .. tostring(orientation))
        return false

    end

    panel.orientation = orientation

    avatarUI.saveConfig()

    avatarUI.log("Updated " .. name .. " panel orientation: " .. orientation)

    return true

end

-----------------------------------------------------------
-- ASSIGN MODULE TO PANEL
-----------------------------------------------------------

function avatarUI.addModuleToPanel(panelName, moduleName)

    local panel = avatarUI.panels[panelName]
    local module = avatarUI.modules[moduleName]

    if not panel then
        avatarUI.log("Unknown panel: " .. tostring(panelName))
        return false
    end

    if not module then
        avatarUI.log("Unknown module: " .. tostring(moduleName))
        return false
    end
    if module.visual == false then
        avatarUI.log("Non Rendering module: " .. tostring(moduleName))
        return false
    end
    if panel.modules[moduleName] then
        avatarUI.log(moduleName .. " is already assigned to " .. panelName)
        return false
    end

    panel.modules[moduleName] = true

    avatarUI.saveConfig()

    avatarUI.log("Assigned " .. moduleName .. " to " .. panelName)

    return true

end

-----------------------------------------------------------
-- REMOVE MODULE FROM PANEL
-----------------------------------------------------------

function avatarUI.removeModuleFromPanel(panelName, moduleName)

    local panel = avatarUI.panels[panelName]

    if not panel then
        avatarUI.log("Unknown panel: " .. tostring(panelName))
        return false
    end

    if not panel.modules[moduleName] then
        return false
    end

    panel.modules[moduleName] = nil

    avatarUI.saveConfig()

    avatarUI.log("Removed " .. moduleName .. " from " .. panelName)

    return true

end

-----------------------------------------------------------
-- LIST PANELS
-----------------------------------------------------------

function avatarUI.listPanels()

    cecho("\n<gold>--- AvatarUI Panels ---\n")

    for name, panel in pairs(avatarUI.panels) do

        local status = panel.enabled
            and "<green>Enabled"
            or "<red>Disabled"

        cecho("  " .. name .. ": " .. status)

        if name == "left" or name == "right" then
            cecho(" | Width: " .. tostring(panel.width))
        else
            cecho(" | Height: " .. tostring(panel.height))
        end

        cecho(" | Orientation: " .. panel.orientation .. "\n")

        for moduleName, assigned in pairs(panel.modules) do

            if assigned then
                cecho("      " .. moduleName .. "\n")
            end

        end

    end

    cecho("<gold>-----------------------\n")

end

function avatarUI.lowerPanelBackgrounds()
    for _, panel in pairs(avatarUI.panels) do
        if panel.container then
            panel.container:lower()
        end
    end
end

-----------------------------------------------------------
-- PANEL MANAGER INITIALISED
-----------------------------------------------------------

avatarUI.log("Panel Manager initialised.")
