
-----------------------------------------------------------
-- AVATAR UI VITALS MODULE
-----------------------------------------------------------
avatarUI.vitals = avatarUI.vitals or {}

local vitals = avatarUI.vitals

--------------------------------------------------
-- Module metadata
--------------------------------------------------

local module = {
    metadata = {
        title = "Vitals",
        description = "Character information and vital gauges",
        version = "1.0.0",
        category = "Character",
        sizing = {
          minWidth = 180,
          preferredWidth = 210,
          maxWidth = 3000,
          minHeight = 130,
          preferredHeight = 360,
          maxHeight = 895
        },
        layout = {
            canScroll = false,
            canCollapse = true,
            canResize = true,
            orientations = {"vertical", "horizontal"}
        }
    },

    settings = {
        showCharacterInfo = {
            type = "boolean",
            default = true
        }
    },

    handlers = {},
    gauges = {},
    info = nil
}

--------------------------------------------------
-- Data helpers
--------------------------------------------------

local function getValue(primary, secondary)
    if primary ~= nil then return primary end
    return secondary
end

local function number(value)
    return tonumber(value)
end

local function formatStatusValue(value)

    if value == nil or value == "" then
        return "Off"
    end

    value = tonumber(value)

    if not value or value == 0 then
        return "Off"
    end

    return tostring(value)

end
--------------------------------------------------
-- Create character information widget
--------------------------------------------------

function module:createInfoWidget()

    if self.info then return end

    self.info = {
        labels = {}
    }

    --------------------------------------------------
    -- BACKGROUND
    --------------------------------------------------

    self.info.background = Geyser.Label:new({
        name = "avatarui_vitals_info_background",
        x = 0,
        y = 0,
        width = 190,
        height = 140
    })

    avatarUI.setWidgetStyle(
        self.info.background,
        "module_background"
    )

    --------------------------------------------------
    -- INFORMATION LABELS
    --------------------------------------------------

    local definitions = {
        {name="character", style="module_title"},
        {name="identity", style="module_subtitle"},
        {name="progression", style="module_body"},
        {name="stats", style="module_indicator"},
        {name="effects", style="module_indicator"},
        {name="position", style="module_secondary"}
    }

    for _, definition in ipairs(definitions) do

        local label = Geyser.Label:new({
            name = "avatarui_vitals_" .. definition.name,
            x = 0,
            y = 0,
            width = 180,
            height = 22
        })

        avatarUI.setWidgetStyle(
            label,
            definition.style
        )

        self.info.labels[definition.name] = label

    end

end

--------------------------------------------------
-- Create gauges
--------------------------------------------------

function module:createGauges()
    local definitions = {
        {name="health", label="Health", style="gauge_health"},
        {name="mana", label="Mana", style="gauge_mana"},
        {name="movement", label="Movement", style="gauge_movement"},
        {name="tnl", label="TNL", style="gauge_tnl"},
        {name="monitor", label="Monitor", style="gauge_monitor"},
        {name="target", label="Target", style="gauge_target"}
    }

    for _, definition in ipairs(definitions) do
        local name = definition.name

        if not self.gauges[name] then
            self.gauges[name] = avatarUI.createGauge(
                "vitals_" .. name,
                {
                    x = 0,
                    y = 0,
                    width = 180,
                    height = 28,
                    label = definition.label,
                    style = definition.style,
                    current = 0,
                    maximum = 100
                }
            )
        end
    end
end

--------------------------------------------------
-- Set gauge visibility and value
--------------------------------------------------

function module:updateGauge(name, current, maximum, text)
    local gauge = self.gauges[name]
    if not gauge then return end

    current = number(current)
    maximum = number(maximum)

    if not current or not maximum or maximum <= 0 then
        gauge:hide()
        return
    end

    gauge:show()

    avatarUI.setGaugeValue(
        "vitals_" .. name,
        current,
        maximum,
        text
    )
end

--------------------------------------------------
-- Character information
--------------------------------------------------

function module:updateCharacterInfo(status, data)

    if not self.info then return end

    status = status or {}
    data = data or {}

    local labels = self.info.labels

    local characterName =
        status.character_name or "Unknown"

    local class =
        status.class or "Unknown"

    local race =
        status.race or "Unknown"

    local level =
        status.level or "?"

    local sublevel =
        status.sublevel or "?"

    local hitroll =
        status.hitroll or "?"

    local damroll =
        status.damroll or "?"

    local armour =
        status.ac or "?"

    local position =
        data.position or "Unknown"

    local surge =
        formatStatusValue(data.surge)

    local quicken =
        formatStatusValue(data.quicken)

    local augment =
        formatStatusValue(data.augment)

    labels.character:echo(
        tostring(characterName),
        "nocolor"
    )

    labels.identity:echo(
        tostring(class) .. "  |  " .. tostring(race),
        "nocolor"
    )

    labels.progression:echo(
        "Level " .. tostring(level) ..
        "  |  Sublevel " .. tostring(sublevel),
        "nocolor"
    )

    labels.stats:echo(
        "Hit: " .. tostring(hitroll) ..
        "   Dam: " .. tostring(damroll) ..
        "   AC: " .. tostring(armour),
        "nocolor"
    )

    labels.effects:echo(
        "Surge: " .. surge ..
        "   Quicken: " .. quicken ..
        "   Augment: " .. augment,
        "nocolor"
    )

    labels.position:echo(
        "Position: " .. tostring(position),
        "nocolor"
    )

end

--------------------------------------------------
-- Read GMCP data
--------------------------------------------------

function module:updateFromGMCP()

    if not gmcp then return end

    local character = gmcp.Char or {}
    local status = character.Status or {}
    local data = character.Vitals or {}

    --------------------------------------------------
    -- HEALTH
    --------------------------------------------------

    local hp = getValue(data.hp, status.health)
    local maxhp = getValue(data.maxhp, status.health_max)

    self:updateGauge("health", hp, maxhp)

    --------------------------------------------------
    -- MANA
    --------------------------------------------------

    local mp = getValue(data.mp, status.mana)
    local maxmp = getValue(data.maxmp, status.mana_max)

    self:updateGauge("mana", mp, maxmp)

    --------------------------------------------------
    -- MOVEMENT
    --------------------------------------------------

    local mv = getValue(data.mv, status.movement)
    local maxmv = getValue(data.maxmv, status.movement_max)

    self:updateGauge("movement", mv, maxmv)

    --------------------------------------------------
    -- TNL
    --------------------------------------------------

    local tnl = getValue(data.tnl, status.experience_tnl)

    local maxTnl = getValue(
        data.maxtnl,
        status.experience_tnl_max
    )

    self:updateGauge("tnl", tnl, maxTnl)

    --------------------------------------------------
    -- MONITOR
    --------------------------------------------------

    self:updateGauge(
        "monitor",
        data.monhp,
        data.maxmonhp
    )

    --------------------------------------------------
    -- TARGET
    --------------------------------------------------

    local opponentName = status.opponent_name

    self:updateGauge(
        "target",
        status.opponent_health,
        status.opponent_health_max,
        opponentName and opponentName ~= "" and
            (
                opponentName .. "  " ..
                tostring(status.opponent_health or 0) ..
                " / " ..
                tostring(status.opponent_health_max or 0)
            )
            or nil
    )

    --------------------------------------------------
    -- CHARACTER INFORMATION
    --------------------------------------------------

    self:updateCharacterInfo(status, data)

end

--------------------------------------------------
-- Layout
--------------------------------------------------

function module:render()

    local panelName =
        avatarUI.configGetModulePanel("Vitals")

    local layout = avatarUI.layout

    --------------------------------------------------
    -- HIDE MODULE WIDGETS
    --------------------------------------------------

    local function hideWidgets()

        if self.info then

            if self.info.background then
                self.info.background:hide()
            end

            for _, label in pairs(self.info.labels or {}) do
                label:hide()
            end

        end

        for _, gauge in pairs(self.gauges) do
            if gauge then
                gauge:hide()
            end
        end

    end

    --------------------------------------------------
    -- VALIDATE MODULE RECTANGLE
    --------------------------------------------------

    if not panelName
        or not layout
        or not layout.moduleRects then

        hideWidgets()
        return

    end

    local rect = layout.moduleRects["Vitals"]

    if not rect
        or rect.width <= 0
        or rect.height <= 0 then

        hideWidgets()
        return

    end

    if not self.info or not self.info.background then
        return
    end

    local x = rect.x
    local y = rect.y
    local width = rect.width
    local height = rect.height

    local labels = self.info.labels
    local background = self.info.background

    --------------------------------------------------
    -- SHOW INFORMATION WIDGETS
    --------------------------------------------------

    background:show()

    for _, label in pairs(labels) do
        label:show()
    end

    --------------------------------------------------
    -- LABEL POSITIONING
    --------------------------------------------------

    local function placeLabel(name, lx, ly, lw, lh)

        local label = labels[name]

        if not label then return end

        label:move(lx, ly)
        label:resize(
            math.max(1, lw),
            math.max(1, lh)
        )

        label:show()

    end

    --------------------------------------------------
    -- VERTICAL SIDE PANELS
    --------------------------------------------------

    if panelName == "left" or panelName == "right" then

        local outerPadding = 6
        local innerPadding = 8

        local infoWidth = math.max(
            1,
            width - outerPadding * 2
        )

        -- Allow the information block to breathe.
        local infoHeight = math.min(
            200,
            math.max(170, math.floor(height * 0.38))
        )

        local infoX = x + outerPadding
        local infoY = y + outerPadding

        background:move(infoX, infoY)
        background:resize(infoWidth, infoHeight)

        --------------------------------------------------
        -- INFORMATION LABELS
        --------------------------------------------------

        local labelX = infoX + innerPadding
        local labelWidth = math.max(
            1,
            infoWidth - innerPadding * 2
        )

        local labelY = infoY + 6
        local gap = 3

        local function addInfoLabel(name, labelHeight)

            placeLabel(
                name,
                labelX,
                labelY,
                labelWidth,
                labelHeight
            )

            labelY = labelY + labelHeight + gap

        end

        addInfoLabel("character", 26)
        addInfoLabel("identity", 20)
        addInfoLabel("progression", 20)
        addInfoLabel("stats", 24)
        addInfoLabel("effects", 30)
        addInfoLabel("position", 20)

        --------------------------------------------------
        -- GAUGES
        --------------------------------------------------

        local gaugeWidth = infoWidth

        local gaugeY =
            infoY + infoHeight + 10

        for _, name in ipairs({
            "health",
            "mana",
            "movement",
            "tnl",
            "monitor",
            "target"
        }) do

            local gauge = self.gauges[name]

            if gauge then

                avatarUI.setGaugeGeometry(
                    "vitals_" .. name,
                    x + outerPadding,
                    gaugeY,
                    gaugeWidth,
                    28
                )

                gauge:show()

                gaugeY = gaugeY + 36

            end

        end

    --------------------------------------------------
    -- HORIZONTAL TOP/BOTTOM PANELS
    --------------------------------------------------

    elseif panelName == "top" or panelName == "bottom" then

        local padding = 4
        local gap = 8

        local infoWidth = math.min(
            280,
            math.max(210, math.floor(width * 0.30))
        )

        infoWidth = math.min(
            infoWidth,
            math.max(1, width - 20)
        )

        local infoX = x + padding
        local infoY = y + padding
        local infoHeight = math.max(1, height - padding * 2)

        background:move(infoX, infoY)
        background:resize(infoWidth, infoHeight)

        --------------------------------------------------
        -- INFORMATION LABELS
        --------------------------------------------------

        local labelX = infoX + 4
        local labelWidth = math.max(1, infoWidth - 8)

        local labelGap = 2
        local labelY = infoY + 2
        local availableLabelHeight = infoHeight - 4

        local labelHeights = {
            character = math.floor(availableLabelHeight * 0.25),
            identity = math.floor(availableLabelHeight * 0.17),
            progression = math.floor(availableLabelHeight * 0.17),
            stats = math.floor(availableLabelHeight * 0.20),
            effects = math.floor(availableLabelHeight * 0.21)
        }

        for _, name in ipairs({
            "character",
            "identity",
            "progression",
            "stats",
            "effects"
        }) do

            local labelHeight = labelHeights[name]

            placeLabel(
                name,
                labelX,
                labelY,
                labelWidth,
                labelHeight
            )

            labelY = labelY + labelHeight + labelGap

        end

        labels.position:hide()

        --------------------------------------------------
        -- GAUGES
        --------------------------------------------------

        local gaugeX = x + padding + infoWidth + 12

        local availableWidth =
            width - infoWidth - padding * 2 - 12

        local gaugeWidth = math.floor(
            (availableWidth - gap * 2) / 3
        )

        local gaugeAreaHeight = height - padding * 2
        local gaugeHeight = math.floor(
            (gaugeAreaHeight - gap) / 2
        )

        if gaugeWidth <= 0 or gaugeHeight <= 0 then

            for _, gauge in pairs(self.gauges) do
                gauge:hide()
            end

            return

        end

        local names = {
            "health",
            "mana",
            "movement",
            "tnl",
            "monitor",
            "target"
        }

        for i, name in ipairs(names) do

            local gauge = self.gauges[name]

            if gauge then

                local column = (i - 1) % 3
                local row = math.floor((i - 1) / 3)

                local gx =
                    gaugeX + column * (gaugeWidth + gap)

                local gy =
                    y + padding +
                    row * (gaugeHeight + gap)

                avatarUI.setGaugeGeometry(
                    "vitals_" .. name,
                    gx,
                    gy,
                    gaugeWidth,
                    gaugeHeight
                )

                gauge:show()

            end

        end


    else

        hideWidgets()

    end

end


--------------------------------------------------
-- Lifecycle
--------------------------------------------------

function module:initialize()
    avatarUI.log("Vitals initialising.")

    self:createInfoWidget()
    self:createGauges()

    self.handlers = {}

    self.handlers[#self.handlers + 1] =
        registerAnonymousEventHandler(
            "gmcp.Char.Status",
            function()
                self:updateFromGMCP()
            end
        )

    self.handlers[#self.handlers + 1] =
        registerAnonymousEventHandler(
            "gmcp.Char.Vitals",
            function()
                self:updateFromGMCP()
            end
        )

    self:refresh()

    avatarUI.log("Vitals initialised.")
end

function module:refresh()
    self:updateFromGMCP()
    self:render()
end

function module:shutdown()

    for _, handler in ipairs(self.handlers) do
        killAnonymousEventHandler(handler)
    end

    self.handlers = {}

    --------------------------------------------------
    -- DELETE INFORMATION WIDGETS
    --------------------------------------------------

    if self.info then

        if self.info.background then

            avatarUI.unregisterStyledWidget(
                self.info.background
            )

            self.info.background:delete()

        end

        for _, label in pairs(self.info.labels or {}) do

            avatarUI.unregisterStyledWidget(label)

            label:delete()

        end

        self.info = nil

    end

    --------------------------------------------------
    -- DELETE GAUGES
    --------------------------------------------------

    for name in pairs(self.gauges) do
        avatarUI.deleteGauge("vitals_" .. name)
    end

    self.gauges = {}

    avatarUI.log("Vitals shut down.")

end

--------------------------------------------------
-- Register module
--------------------------------------------------

avatarUI.registerModule("Vitals", module)

avatarUI.log("Vitals module registered.")
