-----------------------------------------------------------
-- AVATAR UI GROUP MODULE
-----------------------------------------------------------

avatarUI.group = avatarUI.group or {}

local group = avatarUI.group

-----------------------------------------------------------
-- Module definition
-----------------------------------------------------------

local module = {
    metadata = {
        title = "Group",
        description = "Group member status and vital gauges",
        version = "1.0.0",
        category = "Character",

        sizing = {
            minWidth = 190,
            preferredWidth = 225,
            maxWidth = 500,
            minHeight = 100,
            preferredHeight = 360,
            maxHeight = 895
        },

        layout = {
            canScroll = true,
            canCollapse = true,
            canResize = true,
            orientations = {"vertical"},
            allowedPanels = {"left", "right"}
        }
    },

    handlers = {},
    members = {},
    scrollBox = nil,
    pollTimer = nil
}

-----------------------------------------------------------
-- Helpers
-----------------------------------------------------------

local function number(value)
    return tonumber(value) or 0
end

local function safeName(value)
    value = tostring(value or "unknown")
    return value:gsub("[^%w_]", "_")
end

local function getMemberName(member)
    local name = tostring(member.name or "Unknown")

    -- Mob names can arrive as:
    -- A skeleton named marrowrobbie

    local mobName = name:match("^.- named (.+)$")

    if mobName then
        name = mobName
    end

    return name
end

local function isMob(member)
    local level = tostring(member.level or "")
    return level:upper():find("MOB", 1, true) ~= nil
end

local function getPositionColour(position)
    position = tostring(position or ""):upper()

    if position == "BUSY" or position == "STUN" then
        return 128, 0, 128
    elseif position == "REST" or position == "STAND" then
        return 0, 255, 0
    elseif position == "FIGHT" then
        return 255, 0, 0
    end

    return nil
end

local function getThemeColour(styleName)
    local css = avatarUI.getStyle(styleName or "")
    if not css then return nil end

    local colour = css:match("color%s*:%s*([^;]+)")
    if not colour then return nil end

    colour = colour:match("^%s*(.-)%s*$")

    -- RGB format
    local r, g, b = colour:match(
        "rgb%s*%(%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*%)"
    )

    if r then
        return tonumber(r), tonumber(g), tonumber(b)
    end

    -- Hex format
    local hex = colour:match("^#(%x%x%x%x%x%x)$")

    if hex then
        return
            tonumber(hex:sub(1, 2), 16),
            tonumber(hex:sub(3, 4), 16),
            tonumber(hex:sub(5, 6), 16)
    end

    return nil
end


local function setLabelText(widget, text)
    if not widget then return end
    widget:echo(tostring(text or ""))
end

-----------------------------------------------------------
-- Create styled label
-----------------------------------------------------------

function module:createLabel(name, parent, style)
    local widget = Geyser.Label:new({
        name = name,
        x = 0,
        y = 0,
        width = 100,
        height = 20
    }, parent)

    avatarUI.setWidgetStyle(widget, style)

    return widget
end

-----------------------------------------------------------
-- Create scroll container
-----------------------------------------------------------

function module:createScrollBox()
    if self.scrollBox then
        return self.scrollBox
    end

    self.scrollBox = Geyser.ScrollBox:new({
        name = "avatarui_group_scroll",
        x = 0,
        y = 0,
        width = 200,
        height = 300
    })
 
    return self.scrollBox
end

-----------------------------------------------------------
-- Create member row
-----------------------------------------------------------

function module:createMember(memberKey)
    local prefix = "avatarui_group_" .. memberKey

    local row = {
        name = self:createLabel(
            prefix .. "_name",
            self.scrollBox,
            "module_secondary"
        ),

        details = self:createLabel(
            prefix .. "_details",
            self.scrollBox,
            "module_secondary"
        ),

        position = self:createLabel(
            prefix .. "_position",
            self.scrollBox,
            "module_secondary"
        ),

        gauges = {}
    }
        avatarUI.applyTypography(row.name, "module_body")

    avatarUI.applyTypography(
        row.details,
        "module_secondary",
        "small"
    )

    avatarUI.applyTypography(
        row.position,
        "module_secondary",
        "small"
    )

    row.details:setAlignment("right")
    row.position:setAlignment("right")
    local hpName = "group_" .. memberKey .. "_hp"
    local mpName = "group_" .. memberKey .. "_mp"

    row.gauges.hp = avatarUI.createGauge(hpName, {
        x = 0,
        y = 0,
        width = 100,
        height = 16,
        label = "",
        style = "gauge_health",
        current = 0,
        maximum = 100,
        parent = self.scrollBox
    })

    row.gauges.mp = avatarUI.createGauge(mpName, {
        x = 0,
        y = 0,
        width = 100,
        height = 16,
        label = "",
        style = "gauge_mana",
        current = 0,
        maximum = 100,
        parent = self.scrollBox
    })

    row.hpName = hpName
    row.mpName = mpName

    self.members[memberKey] = row

    return row
end

-----------------------------------------------------------
-- Delete member row
-----------------------------------------------------------

function module:deleteMember(memberKey)
    local row = self.members[memberKey]
    if not row then return end

    for _, widget in pairs({
        row.name,
        row.details,
        row.position
    }) do
        if widget then
            avatarUI.unregisterStyledWidget(widget)
            widget:delete()
        end
    end

    avatarUI.deleteGauge(row.hpName)
    avatarUI.deleteGauge(row.mpName)

    self.members[memberKey] = nil
end

-----------------------------------------------------------
-- Update member data
-----------------------------------------------------------

function module:updateMember(member, index)
    local name = getMemberName(member)
    local memberKey = safeName(name:lower())

    local row = self.members[memberKey]

    if not row then
        row = self:createMember(memberKey)
    end

    local race = tostring(member.race or "")
    local class = tostring(member.class or "")
    local position = tostring(member.position or "")

    local leaderValue = tostring(member.leader or ""):lower()
    local groupLeader = gmcp
        and gmcp.Char
        and gmcp.Char.Group
        and (gmcp.Char.Group.leader or gmcp.Char.Group.Leader)
    local isLeader = member.leader == true
        or leaderValue == "1"
        or leaderValue == "true"
        or leaderValue == "yes"
        or leaderValue == "on"
        or (type(groupLeader) == "string"
            and groupLeader:lower() == name:lower())

    local displayName = name

    if isMob(member) then
        displayName = displayName .. " (MOB)"
    end

    -- Name

    row.isLeader = isLeader
    avatarUI.setWidgetStyle(
        row.name,
        isLeader and "module_leader" or "module_body"
    )
    setLabelText(row.name, displayName)

    -- Race and class

    local details = race

    if class ~= "" then
        if details ~= "" then
            details = details .. " - "
        end

        details = details .. class
    end

    setLabelText(row.details, details)

    -- Position

    if position:upper() == "FIGHT" then
        avatarUI.setWidgetStyle(row.position, "module_warning")
    else
        avatarUI.setWidgetStyle(row.position, "module_secondary")
    end
    setLabelText(row.position, position)

    local r, g, b = getPositionColour(position)

    if r and position:upper() ~= "FIGHT" then
        setFgColor(row.position.name, r, g, b)
    end

    -- HP and mana

    local hp = number(member.hp)
    local maxhp = number(member.maxhp)

    local mp = number(member.mp)
    local maxmp = number(member.maxmp)

    avatarUI.setGaugeValue(
        row.hpName,
        hp,
        maxhp,
        tostring(hp) .. "/" .. tostring(maxhp)
    )

    avatarUI.setGaugeValue(
        row.mpName,
        mp,
        maxmp,
        tostring(mp) .. "/" .. tostring(maxmp)
    )
end

-----------------------------------------------------------
-- Update group from GMCP
-----------------------------------------------------------

function module:updateFromGMCP()
    if not gmcp or not gmcp.Char then
        return
    end

    local members = gmcp.Char.Group
        and gmcp.Char.Group.List

    if type(members) ~= "table" then
        return
    end

    local activeMembers = {}

    for index, member in ipairs(members) do
        if type(member) == "table" then
            local name = getMemberName(member)
            local memberKey = safeName(name:lower())

            activeMembers[memberKey] = true

            self:updateMember(member, index)
        end
    end

    -- Remove members no longer in the group.

    local remove = {}

    for memberKey in pairs(self.members) do
        if not activeMembers[memberKey] then
            table.insert(remove, memberKey)
        end
    end

    for _, memberKey in ipairs(remove) do
        self:deleteMember(memberKey)
    end

    self:render()
end

-----------------------------------------------------------
-- Request group data
-----------------------------------------------------------

function module:requestGroup()
    if sendGMCP then
        sendGMCP("char.Group.List")
    end
end

function module:startPolling()
    if self.pollTimer then
        killTimer(self.pollTimer)
        self.pollTimer = nil
    end

    local function poll()
        if not self.enabled then return end

        self:requestGroup()

        self.pollTimer = tempTimer(3, poll)
    end

    self:requestGroup()
    self.pollTimer = tempTimer(3, poll)
end

-----------------------------------------------------------
-- Render
-----------------------------------------------------------

function module:render()

    local panelName =
        avatarUI.configGetModulePanel("Group")

    if not panelName then
        if self.scrollBox then
            self.scrollBox:hide()
        end
        return
    end

    -- Group is only supported in side panels.

    if panelName ~= "left" and panelName ~= "right" then
        if self.scrollBox then
            self.scrollBox:hide()
        end
        return
    end

    local layout = avatarUI.layout

    if not layout or not layout.panels then
        return
    end

    local rect = layout.moduleRects
        and layout.moduleRects["Group"]

    if not rect then
        self.scrollBox:hide()
        return
    end

    if rect.width <= 0 or rect.height <= 0 then
        self.scrollBox:hide()
        return
    end

    self:createScrollBox()

    self.scrollBox:move(rect.x, rect.y)
    self.scrollBox:resize(rect.width, rect.height)
    self.scrollBox:show()

    local padding = 6
    local rowHeight = 42
    local gap = 1

    local width = rect.width - padding * 2
    local y = padding

    local memberKeys = {}

    for memberKey in pairs(self.members) do
        table.insert(memberKeys, memberKey)
    end

    table.sort(memberKeys)

    for _, memberKey in ipairs(memberKeys) do

        local row = self.members[memberKey]

        local nameHeight = 18
        local gaugeHeight = 16

        local positionWidth = 50
        local detailsWidth = 75
        local positionInset = 6

        local nameWidth =
            width - positionWidth - detailsWidth

        local gaugeGap = 4

        local gaugeWidth =
            math.floor((width - gaugeGap) / 2)

        ---------------------------------------------------
        -- PLAYER NAME
        ---------------------------------------------------

        row.name:move(padding, y)
        row.name:resize(nameWidth, nameHeight)

        ---------------------------------------------------
        -- RACE / CLASS
        ---------------------------------------------------

        row.details:move(
            padding + nameWidth,
            y
        )

        row.details:resize(
            detailsWidth - 3,
            nameHeight
        )

        ---------------------------------------------------
        -- POSITION (RIGHT ALIGNED)
        ---------------------------------------------------

        row.position:move(
            padding + nameWidth + detailsWidth + positionInset,
            y
        )

        row.position:resize(
            positionWidth - positionInset,
            nameHeight
        )

        ---------------------------------------------------
        -- GAUGES
        ---------------------------------------------------

        avatarUI.setGaugeGeometry(
            row.hpName,
            padding,
            y + nameHeight-1,
            gaugeWidth,
            gaugeHeight
        )

        avatarUI.setGaugeGeometry(
            row.mpName,
            padding + gaugeWidth + gaugeGap,
            y + nameHeight-1,
            gaugeWidth,
            gaugeHeight
        )

        row.gauges.hp:show()
        row.gauges.mp:show()

        y = y + rowHeight + gap

    end

end


-----------------------------------------------------------
-- Lifecycle
-----------------------------------------------------------

function module:initialize()
    avatarUI.log("Group initialising.")

    self.handlers = {}

    self:createScrollBox()

    self.handlers[#self.handlers + 1] =
        registerAnonymousEventHandler(
            "gmcp.Char.Group.List",
            function()
                self:updateFromGMCP()
            end
        )

    self:startPolling()

    self:updateFromGMCP()
    self:render()

    avatarUI.log("Group initialised.")
end

function module:refresh()
    self:updateFromGMCP()
    self:render()
end

function module:shutdown()
    if self.pollTimer then
        killTimer(self.pollTimer)
        self.pollTimer = nil
    end

    for _, handler in ipairs(self.handlers) do
        killAnonymousEventHandler(handler)
    end

    self.handlers = {}

    local memberKeys = {}

    for memberKey in pairs(self.members) do
        table.insert(memberKeys, memberKey)
    end

    for _, memberKey in ipairs(memberKeys) do
        self:deleteMember(memberKey)
    end

    if self.scrollBox then
        self.scrollBox:delete()
        self.scrollBox = nil
    end

    self.members = {}

    avatarUI.log("Group shut down.")
end

-----------------------------------------------------------
-- Register module
-----------------------------------------------------------

avatarUI.registerModule("Group", module)

avatarUI.log("Group module registered.")
