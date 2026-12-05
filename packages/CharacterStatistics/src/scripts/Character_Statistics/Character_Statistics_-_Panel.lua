-----------------------------------------------------------
-- CHARACTER STATISTICS DASHBOARD
-----------------------------------------------------------

local module = characterStatistics
module.panelVersion = 2
module.filters = module.filters or {
    races = {}, classes = {}, tiers = {}, characters = {}
}
module.filterOptions = module.filterOptions or {}

local function label(name, parent, x, y, width, height, text, style, click)
    local widget = Geyser.Label:new({
        name = name, x = x, y = y, width = width, height = height
    }, parent)
    widget.avatarStyleName = style or "module_background"
    widget.avatarText = text or ""
    module.allPanelWidgets = module.allPanelWidgets or {}
    table.insert(module.allPanelWidgets, widget)
    avatarUI.setWidgetStyle(widget, widget.avatarStyleName)
    widget:echo(widget.avatarText, "nocolor")
    if click then widget:setClickCallback(click) end
    return widget
end

local function clean(value, fallback)
    value = tostring(value or "")
    if value == "" then return fallback end
    return value
end

local function numeric(value)
    if type(value) == "table" and type(value.as_number) == "function" then
        return value:as_number() or 0
    end
    return tonumber(value) or 0
end

local function sortedKeys(set)
    local result = {}
    for value in pairs(set) do table.insert(result, value) end
    table.sort(result, function(a, b) return a:lower() < b:lower() end)
    return result
end

local function tierFor(row)
    local level = numeric(row.level_gained)
    local sublevel = numeric(row.sublevel_gained)
    if sublevel == 999 then return "Lord" end
    if level < 51 and sublevel == level then return "Lowmort" end
    return "Hero"
end

local function allSelected(selection, options)
    if #options == 0 then return true end
    for _, value in ipairs(options) do
        if selection[value] ~= true then return false end
    end
    return true
end

local function dateMonth(value)
    if type(value) == "table" and type(value.as_string) == "function" then
        return value:as_string("%Y-%m")
    end
    local epoch = type(value) == "table" and type(value.as_number) == "function"
        and value:as_number() or tonumber(value)
    if epoch then return os.date("%Y-%m", epoch) end
    local text = tostring(value or "")
    local year, month = text:match("^(%d%d%d%d)%D?(%d%d)")
    if year and month then return year .. "-" .. month end
    return "Unknown"
end

function module:readDashboardRows()
    if not self.levels then
        local callOk, ok, err = pcall(function() return self:initialize() end)
        if not callOk then return {}, tostring(ok) end
        if not ok then return {}, tostring(err) end
    end
    local ok, rows = pcall(function() return db:fetch(self.levels) or {} end)
    if not ok then return {}, tostring(rows) end
    return rows
end

function module:refreshFilterOptions(rows)
    local sets = { races = {}, classes = {}, tiers = {}, characters = {} }
    for _, row in ipairs(rows) do
        sets.races[clean(row.char_race, "Unknown")] = true
        sets.classes[clean(row.char_class, "Unknown")] = true
        sets.characters[clean(row.char_name, "Unknown")] = true
        sets.tiers[tierFor(row)] = true
    end
    for _, tier in ipairs({ "Lowmort", "Hero", "Lord" }) do sets.tiers[tier] = true end

    for key, set in pairs(sets) do
        local previous = self.filterOptions[key] or {}
        local selection = self.filters[key] or {}
        local wasAll = allSelected(selection, previous)
        local options = sortedKeys(set)
        self.filters[key] = selection
        if wasAll then
            for _, value in ipairs(options) do selection[value] = true end
        else
            for _, value in ipairs(options) do
                if selection[value] == nil then selection[value] = false end
            end
        end
        self.filterOptions[key] = options
    end
end

function module:rowMatches(row)
    local checks = {
        { "races", clean(row.char_race, "Unknown") },
        { "classes", clean(row.char_class, "Unknown") },
        { "tiers", tierFor(row) },
        { "characters", clean(row.char_name, "Unknown") }
    }
    for _, check in ipairs(checks) do
        if self.filters[check[1]][check[2]] ~= true then return false end
    end
    return true
end

function module:createFilterColumn(key, title, parent, x, width, charTwoColumn)
    local widgets = self.filterWidgets[key]
    if widgets then return end
    widgets = { rows = {} }
    self.filterWidgets[key] = widgets
    widgets.title = label("character_statistics_filter_title_" .. key,
        parent, x, 0, width, 23, title, "module_header")
    widgets.all = label("character_statistics_filter_all_" .. key,
        parent, x, 24, width, 18, "All", "module_indicator", function()
            for _, value in ipairs(self.filterOptions[key] or {}) do
                self.filters[key][value] = true
            end
            self:renderDashboard()
        end)
    if charTwoColumn then
        widgets.columns = {
            Geyser.Container:new({ name = "character_statistics_char_col_1", x = x, y = 44, width = "50%", height = "-44" }, parent),
            Geyser.Container:new({ name = "character_statistics_char_col_2", x = "50%", y = 44, width = "50%", height = "-44" }, parent)
        }
    else
        widgets.columns = { Geyser.Container:new({ name = "character_statistics_" .. key .. "_options", x = x, y = 44, width = width, height = "-44" }, parent) }
    end
end

function module:renderFilterColumn(key)
    local widgets = self.filterWidgets[key]
    local options = self.filterOptions[key] or {}
    if not widgets then return end
    local columns = widgets.columns
    local splitAt = math.ceil(#options / #columns)
    local used = {}
    for index, value in ipairs(options) do
        local columnIndex = #columns == 2 and (index <= splitAt and 1 or 2) or 1
        local rowIndex = #columns == 2 and ((index - 1) % splitAt) or (index - 1)
        local list = widgets.rows[columnIndex] or {}
        widgets.rows[columnIndex] = list
        local slot = rowIndex + 1
        local row = list[slot]
        if not row then
            local currentValue = value
            row = label("character_statistics_filter_" .. key .. "_" .. index,
                columns[columnIndex], 0, rowIndex * 16, "100%", 15, "", "text_secondary",
                function()
                    local selection = module.filters[key]
                    if allSelected(selection, module.filterOptions[key]) then
                        for _, option in ipairs(module.filterOptions[key]) do selection[option] = option == currentValue end
                    else
                        selection[currentValue] = not selection[currentValue]
                    end
                    module:renderDashboard()
                end)
            row.filterValue = currentValue
            list[slot] = row
        end
        used[columnIndex] = math.max(used[columnIndex] or 0, slot)
        row.filterValue = value
        row:setClickCallback(function()
            local selection = module.filters[key]
            if allSelected(selection, module.filterOptions[key]) then
                for _, option in ipairs(module.filterOptions[key]) do selection[option] = option == row.filterValue end
            else
                selection[row.filterValue] = not selection[row.filterValue]
            end
            module:renderDashboard()
        end)
        row:move(0, rowIndex * 16)
        row:resize("100%", 15)
        local style = module.filters[key][value] and "module_indicator" or "text_secondary"
        avatarUI.setWidgetStyle(row, style)
        row:setFontSize(9)
        row.avatarText = value
        row:echo(value, "nocolor")
        row:show()
    end
    for columnIndex, list in ipairs(widgets.rows) do
        for index = (used[columnIndex] or 0) + 1, #list do list[index]:hide() end
    end
    widgets.all.avatarText = allSelected(self.filters[key], options) and "All" or "Select all"
    widgets.all:echo(widgets.all.avatarText, "nocolor")
end

function module:createStatisticsPanel()
    if self.statisticsPanel and self.panelVersionLoaded == self.panelVersion then return end
    if self.statisticsPanel then
        self.statisticsPanel:delete()
        self.statisticsPanel = nil
    end
    self.allPanelWidgets = {}
    self.panelWidgets, self.filterWidgets = {}, {}
    self.summaryWidgets = { monthRows = {}, areaRows = {} }

    self.statisticsPanel = Geyser.Container:new({
        name = "character_statistics_panel", x = "6%", y = "8%", width = "88%", height = "84%"
    })
    self.panelVersionLoaded = self.panelVersion
    self.panelWidgets.background = label("character_statistics_background", self.statisticsPanel,
        0, 0, "100%", "100%", "", "panel")
    self.panelWidgets.header = label("character_statistics_header", self.statisticsPanel,
        0, 0, "100%", 34, "Character Statistics", "module_header")
    self.panelWidgets.close = label("character_statistics_close", self.statisticsPanel,
        "92%", 0, "8%", 34, "Close", "module_indicator", function() self:closeStatisticsPanel() end)
    self.panelWidgets.refresh = label("character_statistics_refresh", self.statisticsPanel,
        "82%", 0, "10%", 34, "Refresh", "module_indicator", function() self:renderDashboard(true) end)

    self.filterPane = Geyser.Container:new({ name = "character_statistics_filters", x = 10, y = 44, width = "43%", height = "-54" }, self.statisticsPanel)
    self:createFilterColumn("races", "Races", self.filterPane, 0, "20%")
    self:createFilterColumn("classes", "Classes", self.filterPane, "21%", "20%")
    self:createFilterColumn("tiers", "Tiers", self.filterPane, "42%", "16%")
    self:createFilterColumn("characters", "Characters", self.filterPane, "59%", "41%", true)

    self.dashboard = Geyser.Container:new({ name = "character_statistics_dashboard", x = "45%", y = 44, width = "-10", height = "-54" }, self.statisticsPanel)
    self.dashboard.widgets = {}
    local function section(name, title, x, y, w, h)
        local box = Geyser.Container:new({ name = "character_statistics_" .. name, x = x, y = y, width = w, height = h }, self.dashboard)
        self.dashboard.widgets[name] = box
        label("character_statistics_" .. name .. "_title", box, 0, 0, "100%", 23, title, "module_header")
        return box
    end
    self.monthBox = section("monthly", "Levels gained by month", 0, 0, "100%", "30%")
    self.areaBox = section("areas", "Areas by levels gained", 0, "31%", "100%", "40%")
    self.gainBox = section("gains", "Average gains per level", 0, "72%", "100%", "28%")
end

function module:toggleFilter(key, value)
    local selection = self.filters[key]
    if allSelected(selection, self.filterOptions[key]) then
        for _, option in ipairs(self.filterOptions[key]) do selection[option] = option == value end
    else
        selection[value] = not selection[value]
    end
    self:renderDashboard()
end

local function setLabel(widget, text, style)
    widget.avatarText = text
    if style then
        widget.avatarStyleName = style
        avatarUI.setWidgetStyle(widget, style)
    end
    widget:echo(text, "nocolor")
end

function module:renderMonthly(monthly)
    local months = sortedKeys(monthly)
    table.sort(months)
    while #months > 8 do table.remove(months, 1) end
    local maxCount = 1
    for _, month in ipairs(months) do maxCount = math.max(maxCount, monthly[month]) end
    for index = 1, 8 do
        local row = self.summaryWidgets.monthRows[index]
        if not row then
            row = Geyser.Container:new({ name = "character_statistics_month_row_" .. index, x = 0, y = 0, width = "100%", height = 20 }, self.monthBox)
            row.label = label("character_statistics_month_label_" .. index, row, 0, 0, "20%", "100%", "", "text_secondary")
            row.back = label("character_statistics_month_back_" .. index, row, "21%", "15%", "68%", "70%", "", "module_background")
            row.fill = label("character_statistics_month_fill_" .. index, row, "21%", "15%", "1%", "70%", "", "gauge_movement")
            row.count = label("character_statistics_month_count_" .. index, row, "90%", 0, "10%", "100%", "", "text_primary")
            self.summaryWidgets.monthRows[index] = row
        end
        local month = months[index]
        if month then
            row:move(0, 25 + (index - 1) * 19)
            row:show()
            setLabel(row.label, month)
            setLabel(row.count, tostring(monthly[month]))
            row.fill:resize(math.max(1, monthly[month] / maxCount * 100) .. "%", "70%")
        else row:hide() end
    end
end

function module:renderAreas(areas)
    local names = sortedKeys(areas)
    table.sort(names, function(a, b)
        if areas[a] == areas[b] then return a:lower() < b:lower() end
        return areas[a] > areas[b]
    end)
    local maxCount = 1
    for _, name in ipairs(names) do maxCount = math.max(maxCount, areas[name]) end
    for index = 1, 12 do
        local row = self.summaryWidgets.areaRows[index]
        if not row then
            row = Geyser.Container:new({ name = "character_statistics_area_row_" .. index, x = 0, y = 0, width = "100%", height = 19 }, self.areaBox)
            row.label = label("character_statistics_area_label_" .. index, row, 0, 0, "32%", "100%", "", "text_secondary")
            row.back = label("character_statistics_area_back_" .. index, row, "33%", "15%", "56%", "70%", "", "module_background")
            row.fill = label("character_statistics_area_fill_" .. index, row, "33%", "15%", "1%", "70%", "", "gauge_health")
            row.count = label("character_statistics_area_count_" .. index, row, "91%", 0, "9%", "100%", "", "text_primary")
            self.summaryWidgets.areaRows[index] = row
        end
        local area = names[index]
        if area then
            row:move(0, 25 + (index - 1) * 20)
            row:show()
            setLabel(row.label, area)
            setLabel(row.count, tostring(areas[area]))
            row.fill:resize(math.max(1, areas[area] / maxCount * 100) .. "%", "70%")
        else row:hide() end
    end
end

function module:renderGains(hp, mp, count)
    local widgets = self.summaryWidgets.gains
    if not widgets then
        widgets = {
            hp = label("character_statistics_average_hp", self.gainBox, "2%", 32, "48%", 32, "", "gauge_health"),
            mp = label("character_statistics_average_mp", self.gainBox, "51%", 32, "47%", 32, "", "gauge_mana"),
            count = label("character_statistics_gain_count", self.gainBox, 0, "75%", "100%", 20, "", "text_secondary")
        }
        self.summaryWidgets.gains = widgets
    end
    setLabel(widgets.hp, string.format("Average HP: %.1f", count > 0 and hp / count or 0))
    setLabel(widgets.mp, string.format("Average Mana: %.1f", count > 0 and mp / count or 0))
    setLabel(widgets.count, self.dashboardReadError
        and ("Database read failed: " .. tostring(self.dashboardReadError))
        or (tostring(count) .. " level records"))
end

function module:renderDashboard(refreshRows)
    if not self.statisticsPanel then return end
    if refreshRows or not self.dashboardRows then
        local rows, err = self:readDashboardRows()
        self.dashboardRows = rows
        self.dashboardReadError = err
    end
    local rows = self.dashboardRows or {}
    self:refreshFilterOptions(rows)
    for _, key in ipairs({ "races", "classes", "tiers", "characters" }) do self:renderFilterColumn(key) end

    local monthly, areas = {}, {}
    local hp, mp, count = 0, 0, 0
    for _, row in ipairs(rows) do
        if self:rowMatches(row) then
            count = count + 1
            hp = hp + numeric(row.hp_gain)
            mp = mp + numeric(row.mp_gain)
            local month = dateMonth(row.level_time)
            monthly[month] = (monthly[month] or 0) + 1
            local area = clean(row.level_area, "Unknown area")
            areas[area] = (areas[area] or 0) + 1
        end
    end
    self:renderMonthly(monthly)
    self:renderAreas(areas)
    self:renderGains(hp, mp, count)
end

function module:openStatisticsPanel()
    self:createStatisticsPanel()
    self.statisticsPanel:show()
    self.statisticsPanel:raise()
    self:renderDashboard(true)
end

function module:closeStatisticsPanel()
    if self.statisticsPanel then self.statisticsPanel:hide() end
end

function module:initializeStatisticsPanel()
    if not avatarUI or not avatarUI.registerUtilityButton then
        return false, "AvatarUI Utilities is unavailable."
    end
    local registered, registerError = avatarUI.registerUtilityButton(
        "character_statistics", "Statistics", function() module:openStatisticsPanel() end
    )
    if registered and avatarUI.registerThemeRefresher then
        avatarUI.registerThemeRefresher("character_statistics", function()
            if not module.statisticsPanel then return end
            for _, widget in ipairs(module.allPanelWidgets or {}) do
                if widget and widget.avatarStyleName then
                    avatarUI.setWidgetStyle(widget, widget.avatarStyleName)
                    widget:echo(widget.avatarText or "", "nocolor")
                end
            end
            if module.panelWidgets.background then module.panelWidgets.background:lower() end
            module.statisticsPanel:show()
            module.statisticsPanel:raise()
            module:renderDashboard()
        end)
    end
    return registered, registerError
end

local registrationAttempts = 0
local function registerStatisticsUtility()
    local registered, registerError = module:initializeStatisticsPanel()
    if registered then return end
    registrationAttempts = registrationAttempts + 1
    if registrationAttempts < 10 then
        tempTimer(1, registerStatisticsUtility)
    else
        cecho("\n<red>[Character Statistics] Could not register Utilities button: " .. tostring(registerError))
    end
end

registerStatisticsUtility()
