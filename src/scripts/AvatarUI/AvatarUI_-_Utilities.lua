-----------------------------------------------------------
-- AVATARUI ALWAYS-AVAILABLE UTILITIES DOCK
-----------------------------------------------------------

avatarUI = avatarUI or {}

avatarUI.utilities = avatarUI.utilities or {
    buttons = {},
    widgets = {},
    order = {},
    initialized = false
}

local utilities = avatarUI.utilities
utilities.buttons = utilities.buttons or {}
utilities.widgets = utilities.widgets or {}
utilities.order = utilities.order or {}

local function sortedButtons()
    local result = {}
    for _, key in ipairs(utilities.order) do
        local button = utilities.buttons[key]
        if button then
            table.insert(result, button)
        end
    end
    return result
end

function avatarUI.getUtilitiesDockHeight()
    local buttonCount = #sortedButtons()
    local rowCount = math.ceil(buttonCount / 2)
    if rowCount == 0 then
        return 0
    end
    return 22 + (rowCount * 25) + 3
end

local function createWidget(key, x, y, width, height, text, style)
    local widget = utilities.widgets[key]
    if not widget then
        widget = Geyser.Label:new({
            name = "avatarui_utility_" .. key,
            x = x,
            y = y,
            width = width,
            height = height
        }, utilities.container)
        utilities.widgets[key] = widget
    else
        widget:move(x, y)
        widget:resize(width, height)
    end

    avatarUI.setWidgetStyle(widget, style)
    if widget.setFontSize and avatarUI.typography
        and avatarUI.typography.sizes then
        widget:setFontSize(avatarUI.typography.sizes.normal or 11)
    end
    widget:echo(text, "nocolor")
    widget:show()
    return widget
end

function avatarUI.registerUtilityButton(key, label, callback)
    if type(key) ~= "string" or not key:match("^[%w_%-]+$")
        or type(label) ~= "string" or label == ""
        or type(callback) ~= "function" then
        return false, "A utility button needs a key, label, and callback."
    end

    if not utilities.buttons[key] then
        table.insert(utilities.order, key)
    end

    utilities.buttons[key] = { key = key, label = label, callback = callback }
    avatarUI.refreshUtilities()
    return true
end

function avatarUI.unregisterUtilityButton(key)
    if not utilities.buttons[key] then
        return false
    end

    utilities.buttons[key] = nil
    for index, existing in ipairs(utilities.order) do
        if existing == key then
            table.remove(utilities.order, index)
            break
        end
    end

    local widget = utilities.widgets["button_" .. key]
    if widget then
        widget:hide()
    end

    avatarUI.refreshUtilities()
    return true
end

function avatarUI.refreshUtilities()
    if not utilities.container or not avatarUI.layout
        or not avatarUI.layout.utilities then
        return false
    end

    local rect = avatarUI.layout.utilities
    if rect.width <= 0 or rect.height <= 0 then
        utilities.container:hide()
        return false
    end

    local buttons = sortedButtons()
    local rowHeight = 25
    local headerHeight = 22
    local desiredHeight = avatarUI.getUtilitiesDockHeight()
    local height = math.min(rect.height, desiredHeight)

    utilities.container:move(rect.x, rect.y)
    utilities.container:resize(rect.width, height)
    utilities.container:show()

    createWidget("background", 0, 0, rect.width, height,
        "", "module_background")
    createWidget("header", 4, 0, rect.width - 8, headerHeight,
        "Utilities", "text_primary")

    local active = { background = true, header = true }
    for index, button in ipairs(buttons) do
        local row = math.floor((index - 1) / 2)
        local column = (index - 1) % 2
        local buttonWidth = math.floor((rect.width - 12) / 2)
        local x = 4 + (column * (buttonWidth + 4))
        local key = "button_" .. button.key
        local widget = createWidget(
            key, x, headerHeight + (row * rowHeight),
            buttonWidth, rowHeight - 3,
            button.label, "text_primary"
        )
        widget:setClickCallback(function()
            local success, err = pcall(button.callback)
            if not success then
                cecho("\n<red>[AvatarUI Utilities] " .. tostring(err))
            end
        end)
        active[key] = true
    end

    for key, widget in pairs(utilities.widgets) do
        if not active[key] then
            widget:hide()
        end
    end

    -- Keep the background behind every control, regardless of Lua table order.
    utilities.widgets.background:lower()
    utilities.widgets.header:raise()
    for _, button in ipairs(buttons) do
        local widget = utilities.widgets["button_" .. button.key]
        if widget then widget:raise() end
    end

    return true
end

function avatarUI.initializeUtilities()
    if utilities.initialized then
        return true
    end

    utilities.container = Geyser.Container:new({
        name = "avatarui_utilities_container",
        x = 0,
        y = 0,
        width = 1,
        height = 200
    })

    avatarUI.registerUtilityButton("setup", "Setup", function()
        local setupCommands = {
            "config +blind",
            "config +label",
            "config +condition",
            "config +autogroup",
            "config +demonbank"
        }

        for _, command in ipairs(setupCommands) do
            send(command)
        end
    end)

    avatarUI.registerUtilityButton("config", "Config", function()
        if avatarUI.openConfigPanel then
            avatarUI.openConfigPanel()
        end
    end)

    utilities.initialized = true
    avatarUI.refreshUtilities()
    return true
end
