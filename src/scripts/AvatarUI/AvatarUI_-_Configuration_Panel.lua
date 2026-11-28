
avatarUI.configPanel = avatarUI.configPanel or {
    visible = false,
    widgets = {},
    moduleRows = {},
    panelRows = {}
}

local cp = avatarUI.configPanel

--------------------------------------------------
-- Widget helpers
--------------------------------------------------

function avatarUI.configCreateLabel(key, x, y, width, height, text, style, callback)

    local widget = cp.widgets[key]

    if not widget then

        widget = Geyser.Label:new({
            name = "avatarui_config_" .. key,
            x = x,
            y = y,
            width = width,
            height = height
        })

        cp.widgets[key] = widget

    else

        widget:move(x, y)
        widget:resize(width, height)

    end

    -- Apply visual styling.
    if style then
        avatarUI.setWidgetStyle(widget, style)
    end

    -- Apply configuration typography.
    local role = avatarUI.getConfigTypographyRole(key)

    if role then
        avatarUI.applyTypography(widget, style, role)
    end

    widget:echo(text or "", "nocolor")

    if callback then
        widget:setClickCallback(callback)
    end

    return widget

end

function avatarUI.configHideUnused(activeKeys)
    for key, widget in pairs(cp.widgets) do
        if not activeKeys[key] then
            widget:hide()
        else
            widget:show()
        end
    end
end

--------------------------------------------------
-- Module controls
--------------------------------------------------

function avatarUI.configToggleModule(moduleName)
    local module = avatarUI.getModule(moduleName)
    if not module then return end

    if module.enabled then
        avatarUI.disableModule(moduleName)
    else
        avatarUI.enableModule(moduleName)
    end

    avatarUI.refreshConfigPanel()
end

function avatarUI.configDrawModules(activeKeys, startY, originX)

    local names = {}

    for name in pairs(avatarUI.modules) do
        table.insert(names, name)
    end

    table.sort(names)

    local y = startY
    local x = originX + 10

    if #names == 0 then
        local key = "no_modules"

        avatarUI.configCreateLabel(
            key, x, y, 340, 26,
            "No modules registered",
            "text_secondary"
        )

        activeKeys[key] = true
        return y + 32
    end

    for _, name in ipairs(names) do

        local moduleName = name
        local module = avatarUI.modules[name]

        local status = module.enabled and "ON" or "OFF"
        local title = module.metadata
            and module.metadata.title
            or name

        local key = "module_" .. name

        avatarUI.configCreateLabel(
            key, x, y, 340, 28,
            "[" .. status .. "]  " .. title,
            module.enabled and "module_header"
                or "module_background",
            function()
                avatarUI.configToggleModule(moduleName)
            end
        )

        activeKeys[key] = true
        y = y + 32

    end

    return y

end

--------------------------------------------------
-- Panel controls
--------------------------------------------------

function avatarUI.configTogglePanel(panelName)
    local panel = avatarUI.panels[panelName]
    if not panel then return end

    if panel.enabled then
        avatarUI.disablePanel(panelName)
    else
        avatarUI.enablePanel(panelName)
    end

    avatarUI.applyLayout()
    avatarUI.refreshConfigPanel()

    avatarUI.log(
        string.upper(panelName) ..
        " panel " ..
        (panel.enabled and "enabled." or "disabled.")
    )
end


function avatarUI.configAdjustPanelSize(panelName, delta)
    local panel = avatarUI.panels[panelName]
    if not panel then return end

    local isSidePanel =
        panelName == "left" or panelName == "right"

    local currentSize = isSidePanel
        and panel.width
        or panel.height

    local minimum = isSidePanel and 120 or 50
    local maximum = isSidePanel and 500 or 250

    local newSize = math.max(
        minimum,
        math.min(maximum, currentSize + delta)
    )

    if newSize == currentSize then return end

    avatarUI.setPanelSize(panelName, newSize)
    avatarUI.applyLayout()
    avatarUI.refreshConfigPanel()
    avatarUI.saveConfig()
end


function avatarUI.configDrawPanels(activeKeys, startY, originX)

    local names = {"left", "right", "top", "bottom"}

    local y = startY
    local x = originX + 10

    for _, name in ipairs(names) do

        local panelName = name
        local panel = avatarUI.panels[name]

        if panel then

            local isSidePanel =
                name == "left" or name == "right"

            local size = isSidePanel
                and panel.width
                or panel.height

            local status = panel.enabled and "ON" or "OFF"

            local toggleKey = "panel_" .. name

            avatarUI.configCreateLabel(
                toggleKey,
                x, y, 225, 28,
                string.upper(name) ..
                    " [" .. status .. "]  " ..
                    tostring(size) .. " px",
                panel.enabled and "module_header"
                    or "module_background",
                function()
                    avatarUI.configTogglePanel(panelName)
                end
            )

            activeKeys[toggleKey] = true

            local minusKey = "panel_" .. name .. "_minus"

            avatarUI.configCreateLabel(
                minusKey,
                x + 235, y, 40, 28,
                " - ",
                "module_background",
                function()
                    avatarUI.configAdjustPanelSize(
                        panelName, -10
                    )
                end
            )

            activeKeys[minusKey] = true

            local plusKey = "panel_" .. name .. "_plus"

            avatarUI.configCreateLabel(
                plusKey,
                x + 280, y, 40, 28,
                " + ",
                "module_background",
                function()
                    avatarUI.configAdjustPanelSize(
                        panelName, 10
                    )
                end
            )

            activeKeys[plusKey] = true

            y = y + 34

        end
    end

    return y

end

--------------------------------------------------
-- Action buttons
--------------------------------------------------

function avatarUI.configAction(key, x, y, width, text, callback, activeKeys)
    avatarUI.configCreateLabel(
        key, x, y, width, 30,
        text,
        "module_header",
        callback
    )

    activeKeys[key] = true
end



--------------------------------------------------
-- Module assignment
--------------------------------------------------

function avatarUI.configGetModulePanel(moduleName)
    for panelName, panel in pairs(avatarUI.panels) do
        for key, value in pairs(panel.modules) do
            if value == moduleName or key == moduleName then
                return panelName
            end
        end
    end

    return nil
end


function avatarUI.configAssignModule(moduleName, destination)

    local module = avatarUI.getModule(moduleName)

    if not module then
        return false
    end

    if destination ~= "Unassigned" then

        if not avatarUI.panels[destination] then
            avatarUI.log("Invalid panel: " .. tostring(destination))
            return false
        end

        if not avatarUI.moduleAllowsPanel(moduleName, destination) then
            avatarUI.log(
                moduleName .. " cannot be assigned to " .. destination
            )
            return false
        end

    end

    ---------------------------------------------------
    -- REMOVE EXISTING ASSIGNMENTS
    ---------------------------------------------------

    for panelName in pairs(avatarUI.panels) do
        avatarUI.removeModuleFromPanel(panelName, moduleName)
    end

    ---------------------------------------------------
    -- APPLY NEW ASSIGNMENT
    ---------------------------------------------------

    if destination ~= "Unassigned" then
        avatarUI.addModuleToPanel(destination, moduleName)
    end

    ---------------------------------------------------
    -- REFRESH MODULE
    ---------------------------------------------------

    if module.enabled and module.refresh then
        module:refresh()
    end

    avatarUI.refreshConfigPanel()

    return true

end




function avatarUI.configCycleModuleAssignment(moduleName)

    local module = avatarUI.getModule(moduleName)

    if not module then
        return false
    end

    ---------------------------------------------------
    -- BUILD VALID DESTINATIONS
    ---------------------------------------------------

    local destinations = {"Unassigned"}

    for _, panelName in ipairs({
        "left",
        "right",
        "top",
        "bottom"
    }) do

        if avatarUI.moduleAllowsPanel(moduleName, panelName) then
            table.insert(destinations, panelName)
        end

    end

    ---------------------------------------------------
    -- FIND CURRENT ASSIGNMENT
    ---------------------------------------------------

    local current = avatarUI.configGetModulePanel(moduleName)
        or "Unassigned"

    local index = 1

    for i, destination in ipairs(destinations) do

        if destination == current then
            index = i
            break
        end

    end

    ---------------------------------------------------
    -- SELECT NEXT DESTINATION
    ---------------------------------------------------

    local nextIndex = (index % #destinations) + 1
    local nextDestination = destinations[nextIndex]

    if not avatarUI.configAssignModule(
        moduleName,
        nextDestination
    ) then
        return false
    end

    ---------------------------------------------------
    -- SYNCHRONISE SAVED CONFIGURATION
    ---------------------------------------------------

    avatarUI.config.panels = avatarUI.config.panels or {}

    for panelName, panel in pairs(avatarUI.panels) do

        avatarUI.config.panels[panelName] =
            avatarUI.config.panels[panelName] or {}

        local assignments = {}

        for key, value in pairs(panel.modules) do

            local assignedName

            if type(key) == "number" then
                assignedName = value
            elseif value then
                assignedName = key
            end

            if type(assignedName) == "string" then
                table.insert(assignments, assignedName)
            end

        end

        avatarUI.config.panels[panelName].modules = assignments

    end

    avatarUI.saveConfig()

    return true

end


---------------------------------------------------------------------

function avatarUI.configDrawAssignments(activeKeys, startY, originX)

    local names = {}

    for name in pairs(avatarUI.modules) do
        table.insert(names, name)
    end

    table.sort(names)

    local y = startY
    local x = originX + 10

    if #names == 0 then
        return y
    end

    for _, name in ipairs(names) do

        local moduleName = name
        local module = avatarUI.modules[name]

        local title = module.metadata
            and module.metadata.title
            or name

        local destination =
            avatarUI.configGetModulePanel(name)

        destination = destination
            and string.upper(destination)
            or "UNASSIGNED"

        local labelKey = "assign_label_" .. name
        local buttonKey = "assign_button_" .. name

        avatarUI.configCreateLabel(
            labelKey,
            x, y, 185, 28,
            title,
            "module_background"
        )

        activeKeys[labelKey] = true

        avatarUI.configCreateLabel(
            buttonKey,
            x + 190, y, 150, 28,
            destination .. "  >",
            "module_header",
            function()
                avatarUI.configCycleModuleAssignment(
                    moduleName
                )
            end
        )

        activeKeys[buttonKey] = true

        y = y + 32

    end

    return y

end



--------------------------------------------------
--UTILS
--------------------------------------------------

function avatarUI.moduleAllowsPanel(moduleName, panelName)

    local module = avatarUI.modules[moduleName]

    if not module then
        return false
    end

    local allowed = module.metadata
        and module.metadata.allowedPanels

    -- No restrictions defined: allow all registered panels.
    if allowed == nil then
        return avatarUI.panels[panelName] ~= nil
    end

    -- Support both keyed tables and array-style tables.
    if allowed[panelName] == true then
        return true
    end

    for _, name in pairs(allowed) do
        if name == panelName then
            return true
        end
    end

    return false

end


--------------------------------------------------
-- Draw / refresh
--------------------------------------------------



function avatarUI.refreshConfigPanel()

    if not cp.visible then return end

    local activeKeys = {}

    local screenWidth, screenHeight = getMainWindowSize()

    local width = 380
    local height = 800

    local x = math.floor((screenWidth - width) / 2)
    local y = math.floor((screenHeight - height) / 2)

    -- Keep the window inside the screen.
    x = math.max(0, x)
    y = math.max(0, y)

    --------------------------------------------------
    -- BACKGROUND
    --------------------------------------------------

    avatarUI.configCreateLabel(
        "background",
        x, y, width, height,
        "", "panel"
    )

    activeKeys.background = true

    --------------------------------------------------
    -- TITLE
    --------------------------------------------------

    avatarUI.configCreateLabel(
        "title",
        x, y, width, 32,
        "AvatarUI Configuration",
        "module_header"
    )

    activeKeys.title = true

    y = y + 42

    --------------------------------------------------
    -- MODULES
    --------------------------------------------------

    avatarUI.configCreateLabel(
        "modules_heading",
        x + 10, y, 360, 24,
        "MODULES",
        "text_primary"
    )

    activeKeys.modules_heading = true

    y = y + 28

    y = avatarUI.configDrawModules(
        activeKeys, y, x
    )

    y = y + 12

    --------------------------------------------------
    -- PANELS
    --------------------------------------------------

    avatarUI.configCreateLabel(
        "panels_heading",
        x + 10, y, 360, 24,
        "PANELS",
        "text_primary"
    )

    activeKeys.panels_heading = true

    y = y + 28

    y = avatarUI.configDrawPanels(
        activeKeys, y, x
    )

    y = y + 12

    --------------------------------------------------
    -- MODULE ASSIGNMENTS
    --------------------------------------------------

    avatarUI.configCreateLabel(
        "assignment_heading",
        x + 10, y, 360, 24,
        "MODULE ASSIGNMENT",
        "text_primary"
    )

    activeKeys.assignment_heading = true

    y = y + 28

    y = avatarUI.configDrawAssignments(
        activeKeys, y, x
    )

    y = y + 12

--------------------------------------------------
-- TYPOGRAPHY
--------------------------------------------------

y = avatarUI.configDrawTypography(
    activeKeys, y, x
)

y = y + 12

--------------------------------------------------
-- ACTIONS
--------------------------------------------------

    avatarUI.configAction(
        "apply_layout",
        x + 10, y, 160,
        "Apply Layout",
        function()
            avatarUI.applyLayout()
            avatarUI.log("Layout applied.")
        end,
        activeKeys
    )

    avatarUI.configAction(
        "refresh_modules",
        x + 190, y, 160,
        "Refresh Modules",
        function()
            for name, module in pairs(avatarUI.modules) do
             if module.visual ~= false then
                if module.enabled then
                    avatarUI.refreshModule(name)
                end
            end
            end
        end,
        activeKeys
    )

    y = y + 38

--------------------------------------------------
-- THEME
--------------------------------------------------

    avatarUI.configAction(
        "change_theme",
        x + 10, y, 160,
        "Next Theme",
        function()

        --------------------------------------------------
        -- GET REGISTERED THEMES
        --------------------------------------------------

        local themes = {}

        for name in pairs(avatarUI.themes or {}) do
            table.insert(themes, name)
        end

        table.sort(themes)

        if #themes == 0 then
            avatarUI.log("No themes registered.")
            return
        end

        --------------------------------------------------
        -- FIND CURRENT THEME
        --------------------------------------------------

        local current = avatarUI.currentTheme or "default"
        local index = 0

        for i, name in ipairs(themes) do

            if name == current then
                index = i
                break
            end

        end

        --------------------------------------------------
        -- SELECT NEXT THEME
        --------------------------------------------------

        local nextIndex = (index % #themes) + 1
        local nextTheme = themes[nextIndex]

        --------------------------------------------------
        -- APPLY THEME
        --------------------------------------------------

        if avatarUI.setTheme(nextTheme) then
            avatarUI.refreshConfigPanel()
        end

    end,
    activeKeys
)

avatarUI.configAction(
    "close",
    x + 190, y, 160,
    "Close",
    function()
        avatarUI.closeConfigPanel()
    end,
    activeKeys
)

y = y + 38

    --------------------------------------------------
    -- THEME STATUS
    --------------------------------------------------

    avatarUI.configCreateLabel(
        "theme_status",
        x + 10, y, 360, 24,
        "Current theme: " ..
            tostring(avatarUI.currentTheme),
        "text_secondary"
    )

    activeKeys.theme_status = true

    --------------------------------------------------
    -- RESIZE BACKGROUND
    --------------------------------------------------

    local panelHeight = math.max(
        300,
        y - math.floor((screenHeight - height) / 2) + 30
    )

    cp.widgets.background:resize(
        width, panelHeight
    )

    --------------------------------------------------
    -- HIDE UNUSED WIDGETS
    --------------------------------------------------

    avatarUI.configHideUnused(activeKeys)

       --------------------------------------------------
    -- WIDGET ORDER
    --------------------------------------------------

    -- Raise the background above panels and modules.
    cp.widgets.background:raise()

    -- Raise all configuration controls above its background.
    for key in pairs(activeKeys) do

        if key ~= "background" then

            local widget = cp.widgets[key]

            if widget then
                widget:raise()
            end

        end

    end

end


--------------------------------------------------
-- Open / close
--------------------------------------------------

function avatarUI.openConfigPanel()
    cp.visible = true
    avatarUI.refreshConfigPanel()
    avatarUI.log("Configuration panel opened.")
end

function avatarUI.closeConfigPanel()
    cp.visible = false

    for _, widget in pairs(cp.widgets) do
        widget:hide()
    end

    avatarUI.log("Configuration panel closed.")
end

function avatarUI.toggleConfigPanel()
    if cp.visible then
        avatarUI.closeConfigPanel()
    else
        avatarUI.openConfigPanel()
    end
end


function avatarUI.configDrawTypography(activeKeys, y, x)

    --------------------------------------------------
    -- SECTION HEADING
    --------------------------------------------------

    avatarUI.configCreateLabel(
        "typography_heading",
        x + 10, y, 360, 24,
        "TYPOGRAPHY",
        "text_primary"
    )

    activeKeys.typography_heading = true

    y = y + 28

    --------------------------------------------------
    -- FONT FAMILY
    --------------------------------------------------

    local fonts = {
        "Arial",
        "Tahoma",
        "Verdana",
        "Georgia",
        "Courier New"
    }

    avatarUI.configCreateLabel(
        "typography_font_label",
        x + 10, y, 105, 24,
        "Font Family",
        "text_primary"
    )

    activeKeys.typography_font_label = true

    avatarUI.configCreateLabel(
        "typography_font_value",
        x + 120, y, 240, 24,
        tostring(avatarUI.typography.fontFamily) .. "  [Change]",
        "module_header",
        function()

            local current = avatarUI.typography.fontFamily
            local index = 1

            for i, font in ipairs(fonts) do
                if font == current then
                    index = i
                    break
                end
            end

            local nextIndex = (index % #fonts) + 1

            avatarUI.setFontFamily(fonts[nextIndex])
            avatarUI.refreshConfigPanel()

        end
    )

    activeKeys.typography_font_value = true

    y = y + 30

    --------------------------------------------------
    -- FONT SIZE CONTROLS
    --------------------------------------------------

    local roles = {
        "title",
        "heading",
        "normal",
        "small"
    }

    for _, role in ipairs(roles) do

        local roleName = role
        local currentSize = avatarUI.typography.sizes[roleName]

        local labelKey = "typography_" .. roleName .. "_label"
        local minusKey = "typography_" .. roleName .. "_minus"
        local valueKey = "typography_" .. roleName .. "_value"
        local plusKey = "typography_" .. roleName .. "_plus"

        avatarUI.configCreateLabel(
            labelKey,
            x + 10, y, 110, 24,
            roleName:sub(1, 1):upper() .. roleName:sub(2),
            "text_primary"
        )

        activeKeys[labelKey] = true

        avatarUI.configCreateLabel(
            minusKey,
            x + 125, y, 35, 24,
            "-",
            "module_header",
            function()

                avatarUI.setTypography(
                    roleName,
                    avatarUI.typography.sizes[roleName] - 1
                )

                avatarUI.refreshConfigPanel()

            end
        )

        activeKeys[minusKey] = true

        avatarUI.configCreateLabel(
            valueKey,
            x + 165, y, 55, 24,
            tostring(currentSize) .. " pt",
            "text_primary"
        )

        activeKeys[valueKey] = true

        avatarUI.configCreateLabel(
            plusKey,
            x + 225, y, 35, 24,
            "+",
            "module_header",
            function()

                avatarUI.setTypography(
                    roleName,
                    avatarUI.typography.sizes[roleName] + 1
                )

                avatarUI.refreshConfigPanel()

            end
        )

        activeKeys[plusKey] = true

        y = y + 27

    end

    return y

end
avatarUI.log("Configuration panel initialised.")
