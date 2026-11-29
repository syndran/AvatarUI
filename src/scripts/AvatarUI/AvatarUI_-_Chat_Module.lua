
-----------------------------------------------------------
-- AVATAR UI CHAT MODULE
-----------------------------------------------------------

avatarUI = avatarUI or {}
avatarUI.chat = avatarUI.chat or {
    mode = "tabbed",
    selectedTab = "public",
    triggerIds = {}
}

local chatState = avatarUI.chat

-----------------------------------------------------------
-- MODULE DEFINITION
-----------------------------------------------------------

local module = {
    metadata = {
        title = "Chat",
        description = "Public, group and buddy chat consoles",
        version = "1.0.0",
        category = "Communication",

        sizing = {
            minWidth = 180,
            preferredWidth = 225,
            maxWidth = 500,
            minHeight = 160,
            preferredHeight = 360,
            maxHeight = 900
        },

        layout = {
            canScroll = false,
            canCollapse = true,
            canResize = true,
            orientations = {"vertical"},
            allowedPanels = {"left", "right"}
        }
    },

    container = nil,
    consoles = {},
    channelLabels = {},
    modeButton = nil,

    triggerIds = chatState.triggerIds
}

function module:saveConfig()
    return { mode = chatState.mode }
end

function module:loadConfig(saved)
    -- Read the legacy location once so existing user settings survive upgrade.
    local mode = type(saved) == "table" and saved.mode
        or (avatarUI.config and avatarUI.config.chat and avatarUI.config.chat.mode)

    if mode == "tabbed" or mode == "stacked" then
        chatState.mode = mode
    end
end

-----------------------------------------------------------
-- CHANNEL DEFINITIONS
-----------------------------------------------------------

module.channels = {
    {
        id = "public",
        title = "Public"
    },
    {
        id = "group",
        title = "Group"
    },
    {
        id = "buddy",
        title = "Buddy"
    }
}

-----------------------------------------------------------
-- LOGGING
-----------------------------------------------------------

function module:log(message)
    if avatarUI.log then
        avatarUI.log("[Chat] " .. tostring(message))
    end
end

-----------------------------------------------------------
-- CREATE LABEL
-----------------------------------------------------------

function module:createLabel(name, parent, style, text)

    local widget = Geyser.Label:new({
        name = name,
        x = 0,
        y = 0,
        width = 100,
        height = 20
    }, parent)

    avatarUI.setWidgetStyle(widget, style)

    widget:echo(text or "", "nocolor")

    return widget
end

-----------------------------------------------------------
-- CREATE UI
-----------------------------------------------------------

function module:createUI()

    if self.container then
        return
    end

    self.container = Geyser.Container:new({
        name = "avatarui_chat_container",
        x = 0,
        y = 0,
        width = 200,
        height = 300
    })

    -------------------------------------------------------
    -- MODE BUTTON
    -------------------------------------------------------

    self.modeButton = self:createLabel(
        "avatarui_chat_mode",
        self.container,
        "module_indicator",
        "Tabbed"
    )

    self.modeButton:setClickCallback(function()
        self:toggleMode()
    end)

    -------------------------------------------------------
    -- CHANNEL LABELS AND CONSOLES
    -------------------------------------------------------

    for _, channel in ipairs(self.channels) do

        local id = channel.id

        self.channelLabels[id] = self:createLabel(
            "avatarui_chat_tab_" .. id,
            self.container,
            "module_header",
            channel.title
        )

        self.channelLabels[id]:setClickCallback(function()
            self:selectTab(id)
        end)

      self.consoles[id] = Geyser.MiniConsole:new({
          name = "avatarui_chat_console_" .. id,
          x = 0,
          y = 0,
          width = 100,
          height = 100,
          autoWrap = true
      }, self.container)
      
      self.consoles[id]:enableAutoWrap()
      
      self:applyConsoleStyle(self.consoles[id])

        self.consoles[id]:hide()

    end

end

-----------------------------------------------------------
-- SELECT TAB
-----------------------------------------------------------

function module:selectTab(tab)

    if not self.consoles[tab] then
        return
    end

    chatState.selectedTab = tab

    self:render()

end

-----------------------------------------------------------
-- TOGGLE DISPLAY MODE
-----------------------------------------------------------

function module:toggleMode()

    if chatState.mode == "tabbed" then
        chatState.mode = "stacked"
    else
        chatState.mode = "tabbed"
    end

    -- Persist the selected mode.
    avatarUI.saveConfig()

    self:log("Display mode saved: " .. chatState.mode)

    self:render()

end

-----------------------------------------------------------
-- RENDER
-----------------------------------------------------------

function module:render()

    if not self.container then
        return
    end

    local panelName = avatarUI.configGetModulePanel("Chat")

    if panelName ~= "left" and panelName ~= "right" then
        self.container:hide()
        return
    end

    local rect = avatarUI.layout
        and avatarUI.layout.moduleRects
        and avatarUI.layout.moduleRects["Chat"]

    if not rect then
        self.container:hide()
        return
    end

    if rect.width <= 0 or rect.height <= 0 then
        self.container:hide()
        return
    end

    self.container:move(rect.x, rect.y)
    self.container:resize(rect.width, rect.height)
    self.container:show()

    local width = rect.width
    local height = rect.height

    local headerHeight = 25
    local modeWidth = 82

    -------------------------------------------------------
    -- MODE BUTTON
    -------------------------------------------------------

    self.modeButton:move(0, 0)
    self.modeButton:resize(modeWidth, headerHeight)

    self.modeButton:echo(
        chatState.mode == "tabbed" and "Tabbed" or "Stacked",
        "nocolor"
    )

        -------------------------------------------------------
    -- TABBED MODE
    -------------------------------------------------------

    if chatState.mode == "tabbed" then

        local tabWidth = math.floor(
            (width - modeWidth - 4) / 3
        )

        local x = modeWidth + 4

        for _, channel in ipairs(self.channels) do

            local id = channel.id
            local label = self.channelLabels[id]
            local console = self.consoles[id]

            label:move(x, 0)
            label:resize(tabWidth, headerHeight)

            -- Size EVERY console, including hidden consoles.
            console:move(
                0,
                headerHeight + 3
            )

            console:resize(
                width,
                math.max(1, height - headerHeight - 3)
            )

            if chatState.selectedTab == id then

                avatarUI.setWidgetStyle(
                    label,
                    "module_indicator"
                )

                console:show()

            else

                avatarUI.setWidgetStyle(
                    label,
                    "module_header"
                )

                console:hide()

            end
            -- Restore the caption after applying the style.
            label:echo(channel.title, "nocolor")

            x = x + tabWidth

        end
   -------------------------------------------------------
    -- STACKED MODE
    -------------------------------------------------------

    else

        local contentY = headerHeight + 3
        local availableHeight = height - contentY

        local headerRowHeight = 24
        local rowHeight = math.floor(availableHeight / 3)

        for index, channel in ipairs(self.channels) do

            local id = channel.id
            local label = self.channelLabels[id]
            local console = self.consoles[id]

            local y = contentY + ((index - 1) * rowHeight)

            label:move(0, y)
            label:resize(width, headerRowHeight)

            avatarUI.setWidgetStyle(
                label,
                "module_header"
            )
            label:echo(channel.title, "nocolor")
            console:move(
                0,
                y + headerRowHeight
            )

            console:resize(
                width,
                math.max(1, rowHeight - headerRowHeight)
            )

            console:show()

        end

    end

end

-----------------------------------------------------------
-- CAPTURE MESSAGE
-----------------------------------------------------------


function module:captureMessage(destination, removeFromMain)

    local console = self.consoles[destination]

    if not console then
        return
    end

    -- Copy the current line, retaining its foreground colours.
    local formatted = copy2decho()

    if not formatted or formatted == "" then
        return
    end

    -- Remove embedded background colours.
    -- Keep foreground RGB values and other formatting.
    formatted = formatted:gsub(
        "(<[%d,]+):[%d,]+>",
        "%1>"
    )

    -- Send formatted text to the destination console.
    console:decho(formatted .. "\n")

    if removeFromMain then
        deleteLine()
    end

end


-----------------------------------------------------------
-- REMOVE CAPTURE TRIGGERS
-----------------------------------------------------------

function module:removeTriggers()

    for _, triggerId in ipairs(self.triggerIds) do

        if triggerId then
            killTrigger(triggerId)
        end

    end

    self.triggerIds = {}
    chatState.triggerIds = self.triggerIds

end

-----------------------------------------------------------
-- REGISTER CAPTURE TRIGGER
-----------------------------------------------------------

function module:addCaptureTrigger(pattern, destination, removeFromMain)

    local triggerId = tempRegexTrigger(
        pattern,
        function()
            self:captureMessage(
                destination,
                removeFromMain
            )
        end
    )

    if triggerId then

        table.insert(
            self.triggerIds,
            triggerId
        )

    else

        self:log("Failed to create trigger: " .. pattern)

    end

end

-----------------------------------------------------------
-- CREATE ALL CAPTURE TRIGGERS
-----------------------------------------------------------

function module:createTriggers()

    self:removeTriggers()

    -------------------------------------------------------
    -- PUBLIC CHANNELS
    -- Copied to Public and removed from main window.
    -------------------------------------------------------

    local publicPatterns = {

        [[^\w+ lordchats .*$]],
        [[^\w+ herochats .*$]],

        [[^You chat '.*'$]],
        [[^\w+ chats '.*'$]],

        [[^\S+ nchat.*'$]],

        [[^You lordchat '.*'$]],
        [[^You herochat '.*'$]],

        [[^\w+ ask.*$]],
        [[^\S+ nChat.*'$]],

        [[^\w+ exclaim.*$]],
        [[^An Immortal.*$]],
        [[^\w+ teamchats .*$]]

    }

    for _, pattern in ipairs(publicPatterns) do
        self:addCaptureTrigger(
            pattern,
            "public",
            true
        )
    end

    -------------------------------------------------------
    -- SAYS
    -- Copied to Public but NOT removed.
    -------------------------------------------------------

    local sayPatterns = {

        [[^You say '.*'$]],
        [[^\w+ says '.*'$]]

    }

    for _, pattern in ipairs(sayPatterns) do
        self:addCaptureTrigger(
            pattern,
            "public",
            false
        )
    end

    -------------------------------------------------------
    -- TELLS
    -- Copied to Public but NOT removed.
    -------------------------------------------------------

    local tellPatterns = {

        [[^You tell \w+ in your dreams '.*'$]],
        [[^You dream of \w+ telling you '.*'$]],
        [[^You tell \w+ '.*'$]],
        [[^\w+ tells you '.*'$]],
        [[\w+ is asleep, but you tell \w+]],
        [[^You dream of telling \w+]]

    }

    for _, pattern in ipairs(tellPatterns) do
        self:addCaptureTrigger(
            pattern,
            "public",
            false
        )
    end

    -------------------------------------------------------
    -- GROUP CHAT
    -- Copied to Group and removed from main window.
    -------------------------------------------------------

    local groupPatterns = {

        [[^You tell the group '.*'$]],
        [[^.+ tells the group '.*'$]]

    }

    for _, pattern in ipairs(groupPatterns) do
        self:addCaptureTrigger(
            pattern,
            "group",
            true
        )
    end

    -------------------------------------------------------
    -- BUDDY CHAT
    -- Copied to Buddy and removed from main window.
    -------------------------------------------------------

    local buddyPatterns = {

        [[^You buddychat '.*'$]],
        [[^\w+ buddychats '.*'$]]

    }

    for _, pattern in ipairs(buddyPatterns) do
        self:addCaptureTrigger(
            pattern,
            "buddy",
            true
        )
    end

    self:log(
        "Created " .. #self.triggerIds ..
        " chat capture triggers."
    )

end

-----------------------------------------------------------
-- LIFECYCLE
-----------------------------------------------------------

function module:initialize()

    self:log("Initialising.")

    -------------------------------------------------------
    -- RESTORE SAVED DISPLAY MODE
    -------------------------------------------------------

    if chatState.mode ~= "tabbed" and chatState.mode ~= "stacked" then
        chatState.mode = "tabbed"
    end

    self:createUI()
    self:createTriggers()

    self:render()

    self:log("Initialised. Display mode: " .. chatState.mode)

end

-----------------------------------------------------------
-- REFRESH
-----------------------------------------------------------

function module:refresh()

    self:render()

end

-----------------------------------------------------------
-- STYLE
-----------------------------------------------------------
function module:applyConsoleStyle(console)

    if not console then
        return
    end

    local css = avatarUI.getStyle("module_body")

    if not css then
        return
    end

    local background = css:match(
        "background%-color:%s*([^;]+)"
    )

    if background then
        console:setColor(background)
    end

    console:enableAutoWrap()

end
-----------------------------------------------------------
-- SHUTDOWN
-----------------------------------------------------------

function module:shutdown()

    self:log("Shutting down.")

    self:removeTriggers()

    if self.container then
        self.container:delete()
        self.container = nil
    end

    self.consoles = {}
    self.channelLabels = {}
    self.modeButton = nil

    self:log("Shut down.")

end

-----------------------------------------------------------
-- REGISTER MODULE
-----------------------------------------------------------

avatarUI.registerModule("Chat", module)

avatarUI.log("Chat module registered.")
