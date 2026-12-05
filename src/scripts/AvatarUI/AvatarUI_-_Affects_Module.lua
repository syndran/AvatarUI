
-----------------------------------------------------------
-- AVATAR UI AFFECTS MODULE
-----------------------------------------------------------

avatarUI.affects = avatarUI.affects or {}

local module = {
    metadata = {
        title = "Affects",
        category = "Character",

        minWidth = 190,
        preferredWidth = 225,
        maxWidth = 500,

        minHeight = 60,
        preferredHeight = 180,
        maxHeight = 400,

        allowedPanels = {
            left = true,
            right = true,
            top = true,
            bottom = true
        }
    },

    handlers = {},
    labels = {},
    activeAffects = {},
    affectDataAvailable = false,
    knownSkills = {},
    skillGroups = {},
    receivedSkillGroups = {},
    skillDiscoveryStarted = false,
    skillDiscoveryComplete = false,
    skillCharacterName = nil,
    container = nil,
    parentPanel = nil,

    columns = 3,
    rows = 7,

    padding = 5,
    gap = 3,

    -------------------------------------------------------
    -- AFFECT DEFINITIONS
    -------------------------------------------------------

    affectDefinitions = {
        {
            id = "move_hidden",
            label = "Move Hidden",
            spells = {
                "Spell: move hidden"
            }
        },
                {
            id = "sneak",
            label = "Sneak",
            spells = {
                "Spell: sneak"
            }
        },
        {
            id = "invisibility",
            label = "Invisible",
            spells = {
                "Spell: invis"
            }
        },
        {
            id = "sanctuary",
            label = "Sanc",
            spells = {
                "Spell: sanctuary",
                "Spell: iron monk"
            }
        },
                {
            id = "water_breathing",
            label = "Water",
            spells = {
                "Spell: water breathing"
            }
        },
        {
            id = "fly",
            label = "Fly",
            spells = {
                "Spell: fly"
            }
        },
        {
            id = "fortitudes",
            label = "Fort",
            spells = {
                "Spell: fortitudes"
            }
        },
        {
            id = "foci",
            label = "Foci",
            spells = {
                "Spell: foci"
            }
        },
        {
            id = "awen",
            label = "Awen",
            spells = {
                "Spell: awen",
                "Spell: aegis"
            }
        },
        {
            id = "invincibility",
            label = "Invinc",
            spells = {
                "Spell: invincibility"
            }
        },
        {
            id = "steel_skeleton",
            label = "Steel",
            spells = {
                "Spell: steel skeleton"
            }
        },
        {
            id = "iron_skin",
            label = "Iron Skin",
            spells = {
                "Spell: iron skin"
            }
        },
        {
            id = "concentrate",
            label = "Concentrate",
            skillName = "concentrate",
            requiresSkill = true,
            spells = {
                "Spell: concentrate"
            }
        },
        {
            id = "frenzy",
            label = "Frenzy",
            spells = {
                "Spell: frenzy"
            }
        },
        {
          id = "acumen",
          label = "Acumen",
          skillName = "acumen",
          requiresSkill = true,
          spells = {
              "Spell: acumen"
          }
        },
        {
          id = "savvy",
          label = "Savvy",
          skillName = "savvy",
          requiresSkill = true,
          spells = {
              "Spell: savvy"
          }
        },
        {
          id = "mystical_barrier",
          label = "Mystical Barrier",
          skillName = "mystical barrier",
          requiresSkill = true,
          spells = {
              "Spell: mystical barrier"
          }
        }
    }
}

-----------------------------------------------------------
-- LOGGING
-----------------------------------------------------------

function module:log(message)

    if avatarUI.log then
        avatarUI.log("[Affects] " .. tostring(message))
    end

end

-----------------------------------------------------------
-- DURATION PARSING
-----------------------------------------------------------

function module:getDuration(value)

    if value == nil then
        return nil
    end

    value = tostring(value):lower()

    if value == "continuous" then
        return "Continuous"
    end

    local descriptions = {
        ["seems to be wavering"] = "Wavering",
        ["for a very long time"] = "Very Long",
        ["for seemingly forever"] = "Forever",
        ["for a long time"] = "Long",
        ["for a while"] = "A While",
        ["for a small amount of time"] = "Small",
        ["for a tiny amount of time"] = "Tiny"
    }

    for phrase, result in pairs(descriptions) do

        if value:find(phrase, 1, true) then
            return result
        end

    end

    -- Example: "for 48 hours"
    local amount = value:match("for%s+(%d+)%s+[%a]+")

    -- Example: "48 hours"
    if not amount then
        amount = value:match("(%d+)%s+[%a]+%s*$")
    end

    -- Example: "48"
    if not amount then
        amount = value:match("^(%d+)$")
    end

    return amount

end

-----------------------------------------------------------
-- GET AFFECT VALUE
-----------------------------------------------------------

function module:getAffectValue(definition, gmcpAffects)

    if type(gmcpAffects) ~= "table" then
        return nil
    end

    for _, spellName in ipairs(definition.spells) do

        local value = gmcpAffects[spellName]

        if value ~= nil then
            return value
        end

        -- Case-insensitive lookup
        local target = spellName:lower()

        for key, affectValue in pairs(gmcpAffects) do

            if tostring(key):lower() == target then
                return affectValue
            end

        end

    end

    return nil

end

-----------------------------------------------------------
-- SKILL DISCOVERY
-----------------------------------------------------------

function module:requestSkillGroups()

    if self.skillDiscoveryStarted then
        return
    end

    self.skillDiscoveryStarted = true

    self:log("Sending char.skills.get request.")

    sendGMCP("char.skills.get")

end

-----------------------------------------------------------
-- RESET CHARACTER SKILL DISCOVERY
-----------------------------------------------------------

function module:resetSkillDiscovery()

    self.skillGroups = {}
    self.receivedSkillGroups = {}
    self.knownSkills = {}
    self.skillDiscoveryStarted = false
    self.skillDiscoveryComplete = false
    self.skillCharacterName = nil

end

-----------------------------------------------------------
-- HANDLE CHARACTER STATUS / LOGIN READINESS
-----------------------------------------------------------

function module:handleStatusUpdate()

    local status = gmcp
        and gmcp.Char
        and gmcp.Char.Status

    local characterName = type(status) == "table"
        and status.character_name

    if type(characterName) == "string" then
        if self.skillCharacterName
            and self.skillCharacterName ~= characterName then
            self:resetSkillDiscovery()
        end

        self.skillCharacterName = characterName
    end

    self:updateFromGMCP()

    if not self.skillDiscoveryStarted then
        self:requestSkillGroups()
    end

end


-----------------------------------------------------------
-- HANDLE SKILL DISCOVERY RESPONSES
-----------------------------------------------------------

function module:handleSkillResponse()

    local skills = gmcp
        and gmcp.Char
        and gmcp.Char.Skills

    self:log("Received gmcp.Char.Skills event.")

    if type(skills) ~= "table" then
        self:log("ERROR: gmcp.Char.Skills is not a table.")
        return
    end

    -------------------------------------------------------
    -- AVAILABLE GROUPS
    -------------------------------------------------------

    local groups = skills.Groups

    if type(groups) ~= "table"
        and type(skills.Groups) == "string" then
        groups = { skills.Groups }
    end

    if type(groups) == "table" and #self.skillGroups == 0 then

        self.skillGroups = groups

        self:log("Found " .. #groups .. " skill groups.")

        for _, group in ipairs(groups) do

            self:log("Requesting skill group: " .. group)

            sendGMCP(string.format(
                'char.skills.get {"group":"%s"}',
                group
            ))

        end

    end

    -------------------------------------------------------
    -- RECEIVED SPELL LIST
    -------------------------------------------------------

    local list = skills.List

    if type(list) == "table"
        and type(list.group) == "string"
        and type(list.list) == "table" then

        local group = list.group

        if not self.receivedSkillGroups[group] then

            local count = 0

            for _, spell in ipairs(list.list) do

                if type(spell) == "string" then
                    self.knownSkills[spell:lower()] = true
                    count = count + 1
                end

            end

            self.receivedSkillGroups[group] = true

            self:log(
                "Received " .. count .. " skills from " .. group
            )

            self:updateFromGMCP()

        end

    end

end

-----------------------------------------------------------
-- CHECK WHETHER CHARACTER KNOWS SPELL
-----------------------------------------------------------

function module:hasRequiredSkill(definition)

    if not definition.requiresSkill then
        return true
    end

    if not definition.skillName then
        return false
    end

    return self.knownSkills[
        definition.skillName:lower()
    ] == true

end


-----------------------------------------------------------
-- GET VISIBLE AFFECT DEFINITIONS
-----------------------------------------------------------

function module:getTrackedDefinitions()

    local tracked = {}

    for _, definition in ipairs(self.affectDefinitions) do

        if self:hasRequiredSkill(definition) then

            table.insert(tracked, definition)

        end

    end

    return tracked

end
-----------------------------------------------------------
-- CREATE CONTAINER
-----------------------------------------------------------


function module:createContainer(panel)

    local validPanels = {
        left = true,
        right = true,
        top = true,
        bottom = true
    }

    if not validPanels[panel] then
        self:log("Invalid panel: " .. tostring(panel))
        return false
    end

    self.container = Geyser.Container:new({
        name = "avatarui_affects_container",
        x = 0,
        y = 0,
        width = 100,
        height = 100
    })

    self.parentPanel = panel

    self:createLabels()

    return true
end


-----------------------------------------------------------
-- CREATE LABEL
-----------------------------------------------------------

function module:createLabel(definition)

    local widget = Geyser.Label:new({
        name = "avatarui_affect_" .. definition.id,
        x = 0,
        y = 0,
        width = 100,
        height = 20
    }, self.container)

    avatarUI.setWidgetStyle(widget, "module_body")

    self.labels[definition.id] = widget

    return widget

end

-----------------------------------------------------------
-- CREATE ALL LABELS
-----------------------------------------------------------

function module:createLabels()

    for _, definition in ipairs(self.affectDefinitions) do

        if not self.labels[definition.id] then
            self:createLabel(definition)
        end

    end

end

-----------------------------------------------------------
-- UPDATE FROM GMCP
-----------------------------------------------------------

function module:updateFromGMCP()

    local gmcpAffects = gmcp
        and gmcp.Char
        and gmcp.Char.Status
        and gmcp.Char.Status.affects

    self.affectDataAvailable = type(gmcpAffects) == "table"

    if not self.affectDataAvailable then
        if self.container then
            self.container:hide()
        end

        return
    end

    local active = {}

    local definitions = self:getTrackedDefinitions()

    for _, definition in ipairs(definitions) do

        local value = self:getAffectValue(
            definition,
            gmcpAffects
        )

        local duration = self:getDuration(value)

        local display = definition.label

        if value ~= nil and duration then
            display = display .. " - " .. duration
        end

        active[definition.id] = {
            id = definition.id,
            text = display,
            present = value ~= nil
        }

    end

    self.activeAffects = active

    self:render()

end


-----------------------------------------------------------
-- GRID SETTINGS
-----------------------------------------------------------

function module:setGrid(columns, rows)

    columns = tonumber(columns)
    rows = tonumber(rows)

    if not columns or columns < 1 then
        self:log("Columns must be at least 1.")
        return false
    end

    if not rows or rows < 1 then
        self:log("Rows must be at least 1.")
        return false
    end

    self.columns = math.floor(columns)
    self.rows = math.floor(rows)

    self:render()

    self:log(
        "Grid set to "
        .. self.columns
        .. " columns x "
        .. self.rows
        .. " rows."
    )

    return true

end

-----------------------------------------------------------
-- RENDER
-----------------------------------------------------------

function module:render()

    if not self.affectDataAvailable then
        if self.container then
            self.container:hide()
        end

        return
    end

    local panel = avatarUI.configGetModulePanel("Affects")

    local rect = avatarUI.layout
        and avatarUI.layout.moduleRects
        and avatarUI.layout.moduleRects["Affects"]

    if not rect then
        return
    end

    if not self.container or self.parentPanel ~= panel then

        if self.container then

            self.container:hide()
            self.container:delete()

            self.container = nil
            self.labels = {}

        end

        if not self:createContainer(panel) then
            return
        end

    end

    -------------------------------------------------------
    -- CONTAINER
    -------------------------------------------------------

    self.container:move(rect.x, rect.y)
    self.container:resize(rect.width, rect.height)
    self.container:show()

    -------------------------------------------------------
    -- TRACKED DEFINITIONS
    -------------------------------------------------------

    local definitions = self:getTrackedDefinitions()

    local trackedIds = {}

    for _, definition in ipairs(definitions) do
        trackedIds[definition.id] = true
    end

    -------------------------------------------------------
    -- HIDE UNAVAILABLE LABELS
    -------------------------------------------------------

    for id, widget in pairs(self.labels) do

        if not trackedIds[id] then
            widget:hide()
        end

    end

    if #definitions == 0 then
        return
    end

    -------------------------------------------------------
    -- GRID DIMENSIONS
    -------------------------------------------------------

    local columns = math.max(1, self.columns)

    local requiredRows = math.ceil(
        #definitions / columns
    )

    local rows = requiredRows
    --math.max(self.rows,requiredRows)

    local padding = self.padding
    local gap = self.gap

    local availableWidth =
        rect.width - (padding * 2) - (gap * (columns - 1))

    local availableHeight =
        rect.height - (padding * 2) - (gap * (rows - 1))

    local cellWidth = availableWidth / columns
    local cellHeight = availableHeight / rows

    -------------------------------------------------------
    -- POSITION LABELS
    -------------------------------------------------------

    for index, definition in ipairs(definitions) do

        local affect = self.activeAffects[definition.id]
        local widget = self.labels[definition.id]

        if widget and affect then

            local gridIndex = index - 1

            local column = gridIndex % columns
            local row = math.floor(gridIndex / columns)

            local x = padding
                + column * (cellWidth + gap)

            local y = padding
                + row * (cellHeight + gap)

            widget:move(x, y)
            widget:resize(cellWidth, cellHeight)

            widget:echo(affect.text)

            if affect.present then

                avatarUI.setWidgetStyle(
                    widget,
                    "module_good"
                )

            else

                avatarUI.setWidgetStyle(
                    widget,
                    "module_warning"
                )

            end

            widget:setAlignment("center")
            widget:show()

        end

    end

end

-----------------------------------------------------------
-- INITIALIZE
-----------------------------------------------------------
function module:initialize()

    self:log("Initializing.")

    self.handlers = {}
    self.affectDataAvailable = false
    self:resetSkillDiscovery()

    -------------------------------------------------------
    -- STATUS UPDATES
    -------------------------------------------------------

    self.handlers.status = registerAnonymousEventHandler(
        "gmcp.Char.Status",
        function()
            self:handleStatusUpdate()
        end
    )

    -------------------------------------------------------
    -- RESET SKILLS AFTER GMCP RECONNECTS
    -------------------------------------------------------

    self.handlers.protocol = registerAnonymousEventHandler(
        "sysProtocolEnabled",
        function(_, protocol)
            if protocol == "GMCP" then
                self:resetSkillDiscovery()
            end
        end
    )

    -------------------------------------------------------
    -- SKILL UPDATES
    -------------------------------------------------------

    self.handlers.skills = registerAnonymousEventHandler(
        "gmcp.Char.Skills",
        function()
            self:handleSkillResponse()
        end
    )

    -------------------------------------------------------
    -- HANDLE AN ALREADY-LOGGED-IN CHARACTER
    -------------------------------------------------------

    if gmcp and gmcp.Char and gmcp.Char.Status then
        self:handleStatusUpdate()
    else
        self:updateFromGMCP()
    end

end

-----------------------------------------------------------
-- REFRESH
-----------------------------------------------------------

function module:refresh()

    self:updateFromGMCP()

end

-----------------------------------------------------------
-- SHUTDOWN
-----------------------------------------------------------

function module:shutdown()

    self:log("Shutting down.")

    -------------------------------------------------------
    -- REMOVE EVENT HANDLERS
    -------------------------------------------------------

    for _, handler in pairs(self.handlers) do

        if handler then
            killAnonymousEventHandler(handler)
        end

    end

    self.handlers = {}

    -------------------------------------------------------
    -- REMOVE LABELS
    -------------------------------------------------------

    for _, widget in pairs(self.labels) do

        if widget then

            if avatarUI.unregisterStyledWidget then
                avatarUI.unregisterStyledWidget(widget)
            end

            widget:hide()
            widget:delete()

        end

    end

    self.labels = {}

    -------------------------------------------------------
    -- REMOVE CONTAINER
    -------------------------------------------------------

    if self.container then
        self.container:hide()
        self.container:delete()
        self.container = nil
    end

    self.parentPanel = nil
    self.activeAffects = {}
    self.affectDataAvailable = false

end

-----------------------------------------------------------
-- REGISTER MODULE
-----------------------------------------------------------

avatarUI.registerModule("Affects", module)

-----------------------------------------------------------
-- END AFFECTS MODULE
-----------------------------------------------------------
