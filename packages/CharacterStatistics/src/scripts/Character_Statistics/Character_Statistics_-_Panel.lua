-----------------------------------------------------------
-- CHARACTER STATISTICS AVERAGES PANEL
-----------------------------------------------------------

local module = characterStatistics
module.panelRows = module.panelRows or {}
module.viewMode = module.viewMode or "race"

local metricDefinitions = {
    { field = "hp_gain", label = "HP", style = "gauge_health" },
    { field = "mp_gain", label = "MP", style = "gauge_mana" },
    { field = "mv_gain", label = "MV", style = "gauge_movement" },
    { field = "prac_gain", label = "Prac", style = "gauge_tnl" }
}

local function label(name, parent, x, y, width, height, text, style)
    local widget = Geyser.Label:new({
        name = name, x = x, y = y, width = width, height = height
    }, parent)
    avatarUI.setWidgetStyle(widget, style)
    widget:echo(text or "", "nocolor")
    widget.avatarText = text or ""
    return widget
end

function module:createStatisticsPanel()
    if self.statisticsPanel then
        return
    end

    self.statisticsPanel = Geyser.Container:new({
        name = "character_statistics_panel",
        x = "8%", y = "10%", width = "84%", height = "80%"
    })

    self.panelWidgets = {}
    self.panelWidgets.background = label(
        "character_statistics_background", self.statisticsPanel,
        0, 0, "100%", "100%", "", "panel"
    )
    self.panelWidgets.header = label(
        "character_statistics_header", self.statisticsPanel,
        0, 0, "100%", 34, "Character Statistics", "module_header"
    )
    self.panelWidgets.close = label(
        "character_statistics_close", self.statisticsPanel,
        "92%", 0, "8%", 34, "Close", "module_indicator"
    )
    self.panelWidgets.close:setClickCallback(function()
        self:closeStatisticsPanel()
    end)

    local buttonDefinitions = {
        { "race", "Races", "25%" },
        { "class", "Classes", "40%" },
        { "character", "Characters", "55%" },
        { "refresh", "Refresh", "75%" }
    }

    for _, definition in ipairs(buttonDefinitions) do
        local key, text, x = unpack(definition)
        local button = label(
            "character_statistics_button_" .. key,
            self.statisticsPanel, x, 42, "14%", 28,
            text, "module_indicator"
        )
        button:setClickCallback(function()
            if key == "refresh" then
                self:renderAverages()
            else
                self.viewMode = key
                self.viewFilter = nil
                self:renderAverages()
            end
        end)
        self.panelWidgets[key] = button
    end

    self.panelWidgets.instructions = label(
        "character_statistics_instructions", self.statisticsPanel,
        10, 74, "-20", 26,
        "Type race [name], class [name], character [name], or all below.",
        "text_secondary"
    )

    self.chart = Geyser.Container:new({
        name = "character_statistics_chart",
        x = 10, y = 106, width = "-20", height = "-166"
    }, self.statisticsPanel)

    self.panelConsole = Geyser.MiniConsole:new({
        name = "character_statistics_filter_console",
        x = 10, y = "-52", width = "-20", height = 42,
        autoWrap = true,
        scrollBar = false
    }, self.statisticsPanel)
    self.panelConsole:enableCommandLine()
    self.panelConsole:setCmdAction(function(input)
        self:handleStatisticsFilter(input)
    end)
    avatarUI.setWidgetStyle(self.panelConsole, "module_body")
end

function module:openStatisticsPanel()
    self:createStatisticsPanel()
    self.statisticsPanel:show()
    self.statisticsPanel:raise()
    self:renderAverages()
end

function module:closeStatisticsPanel()
    if self.statisticsPanel then
        self.statisticsPanel:hide()
    end
end

function module:handleStatisticsFilter(input)
    local mode, filter = tostring(input or ""):match("^%s*(%S+)%s*(.-)%s*$")
    mode = (mode or "all"):lower()

    if mode == "all" then
        self.viewMode = "race"
        self.viewFilter = nil
    elseif mode == "race" or mode == "class" or mode == "character" then
        self.viewMode = mode
        self.viewFilter = filter ~= "" and filter or nil
    else
        self.panelConsole:echo(
            "Use race [name], class [name], character [name], or all.\n"
        )
        return
    end

    self:renderAverages()
end

function module:collectAverages()
    if not self.levels then
        self.panelConsole:echo("Statistics database is unavailable.\n")
        return {}
    end

    local field = self.viewMode == "class" and "char_class"
        or (self.viewMode == "character" and "char_name" or "char_race")
    local rows = db:fetch(self.levels) or {}
    local grouped = {}

    for _, row in ipairs(rows) do
        local value = tostring(row[field] or "Unknown")
        local matchesFilter = not self.viewFilter
            or value:lower() == self.viewFilter:lower()

        if matchesFilter then
            local group = grouped[value]
            if not group then
                group = { name = value, count = 0 }
                for _, metric in ipairs(metricDefinitions) do
                    group[metric.field] = 0
                end
                grouped[value] = group
            end

            group.count = group.count + 1
            for _, metric in ipairs(metricDefinitions) do
                group[metric.field] = group[metric.field]
                    + (tonumber(row[metric.field]) or 0)
            end
        end
    end

    local result = {}
    for _, group in pairs(grouped) do
        for _, metric in ipairs(metricDefinitions) do
            group[metric.field] = group[metric.field] / group.count
        end
        table.insert(result, group)
    end

    table.sort(result, function(a, b)
        if a.hp_gain == b.hp_gain then
            return a.name:lower() < b.name:lower()
        end
        return a.hp_gain > b.hp_gain
    end)

    return result
end

function module:renderAverages()
    if not self.statisticsPanel then
        return
    end

    local averages = self:collectAverages()
    local title = self.viewFilter
        and (self.viewMode .. " averages: " .. self.viewFilter)
        or ("Average gains by " .. self.viewMode)
    self.panelConsole:echo(title .. " (" .. #averages .. " groups)\n")

    local visibleCount = math.min(#averages, 12)
    for rowIndex = 1, 12 do
        local row = self.panelRows[rowIndex]
        if not row then
            row = Geyser.Container:new({
                name = "character_statistics_row_" .. rowIndex,
                x = 0, y = 0, width = "100%", height = 34
            }, self.chart)
            row.nameLabel = label(
                "character_statistics_row_name_" .. rowIndex,
                row, 0, 0, "24%", "100%", "", "text_primary"
            )
            row.bars = {}
            for metricIndex, metric in ipairs(metricDefinitions) do
                local x = (24 + (metricIndex - 1) * 19) .. "%"
                local back = label(
                    "character_statistics_bar_back_" .. rowIndex .. "_" .. metricIndex,
                    row, x, "25%", "17%", "50%", "", "module_background"
                )
                local fill = label(
                    "character_statistics_bar_fill_" .. rowIndex .. "_" .. metricIndex,
                    row, x, "25%", "50%", "50%", "", metric.style
                )
                local value = label(
                    "character_statistics_bar_value_" .. rowIndex .. "_" .. metricIndex,
                    row, x, "25%", "17%", "50%", "", "text_primary"
                )
                row.bars[metricIndex] = { back = back, fill = fill, value = value }
            end
            self.panelRows[rowIndex] = row
        end

        if rowIndex <= visibleCount then
            local data = averages[rowIndex]
            row:move(0, (rowIndex - 1) * 38)
            row:show()
            row.nameLabel.avatarText = data.name .. " (" .. data.count .. ")"
            row.nameLabel:echo(row.nameLabel.avatarText, "nocolor")

            for metricIndex, metric in ipairs(metricDefinitions) do
                local maxValue = 0
                for _, candidate in ipairs(averages) do
                    maxValue = math.max(maxValue, candidate[metric.field])
                end
                local fraction = maxValue > 0
                    and data[metric.field] / maxValue or 0
                local bar = row.bars[metricIndex]
                bar.fill:resize(
                    math.max(1, fraction * 17) .. "%",
                    "50%"
                )
                bar.value.avatarText = metric.label .. " "
                    .. string.format("%.1f", data[metric.field])
                bar.value:echo(bar.value.avatarText, "nocolor")
                bar.fill:raise()
                bar.value:raise()
            end
        else
            row:hide()
        end
    end

    if #averages == 0 then
        self.panelConsole:echo("No level records match this view yet.\n")
    elseif #averages > visibleCount then
        self.panelConsole:echo(
            "Showing the top " .. visibleCount .. " of " .. #averages .. " groups by average HP gain.\n"
        )
    end
end

function module:initializeStatisticsPanel()
    if not avatarUI or not avatarUI.registerUtilityButton then
        return false, "AvatarUI Utilities is unavailable."
    end
    local registered, registerError = avatarUI.registerUtilityButton(
        "character_statistics",
        "Statistics",
        function() module:openStatisticsPanel() end
    )

    if registered and avatarUI.registerThemeRefresher then
        avatarUI.registerThemeRefresher("character_statistics", function()
            if not module.statisticsPanel then
                return
            end

            for _, widget in pairs(module.panelWidgets or {}) do
                if widget and widget.avatarStyleName then
                    avatarUI.setWidgetStyle(widget, widget.avatarStyleName)
                    widget:echo(widget.avatarText or "", "nocolor")
                end
            end

            if module.panelWidgets.background then
                module.panelWidgets.background:lower()
            end
            for _, key in ipairs({
                "header", "close", "race", "class", "character",
                "refresh", "instructions"
            }) do
                local widget = module.panelWidgets[key]
                if widget then widget:raise() end
            end

            for _, row in pairs(module.panelRows or {}) do
                if row.nameLabel then
                    avatarUI.setWidgetStyle(
                        row.nameLabel, row.nameLabel.avatarStyleName
                    )
                    row.nameLabel:echo(row.nameLabel.avatarText or "", "nocolor")
                    row.nameLabel:raise()
                end
                for _, bar in ipairs(row.bars or {}) do
                    if bar.back then bar.back:raise() end
                    for _, key in ipairs({ "fill", "value" }) do
                        local widget = bar[key]
                        if widget and widget.avatarStyleName then
                            avatarUI.setWidgetStyle(widget, widget.avatarStyleName)
                            widget:echo(widget.avatarText or "", "nocolor")
                            widget:raise()
                        end
                    end
                end
            end

            if module.panelConsole then
                module.panelConsole:clear()
            end
            module:renderAverages()
        end)
    end

    return registered, registerError
end

local registrationAttempts = 0
local function registerStatisticsUtility()
    local registered, registerError = module:initializeStatisticsPanel()
    if registered then
        return
    end

    registrationAttempts = registrationAttempts + 1
    if registrationAttempts < 10 then
        tempTimer(1, registerStatisticsUtility)
    else
        cecho("\n<red>[Character Statistics] Could not register Utilities button: "
            .. tostring(registerError))
    end
end

registerStatisticsUtility()
