-----------------------------------------------------------
-- INVENTORY MANAGER SEARCH PANEL
-----------------------------------------------------------

local manager = inventoryManager
local panelVersion = 4
local rebuildPanel = manager.panel and manager.panelVersion ~= panelVersion

if rebuildPanel then
    if manager.panel.delete then
        manager.panel:delete()
    else
        manager.panel:hide()
    end
    manager.panel = nil
    manager.panelWidgets = {}
    manager.resultWidgets = {}
    manager.typeWidgets = {}
end

manager.panelVersion = panelVersion
manager.panelWidgets = manager.panelWidgets or {}
manager.resultWidgets = manager.resultWidgets or {}
manager.typeWidgets = manager.typeWidgets or {}
manager.panelView = manager.panelView or { kind = "character" }

local function panelLabel(key, parent, x, y, width, height, text, style)
    local widget = Geyser.Label:new({
        name = "inventory_manager_panel_" .. key,
        x = x, y = y, width = width, height = height
    }, parent)
    avatarUI.setWidgetStyle(widget, style)
    widget.avatarText = text or ""
    widget.avatarStyleName = style
    widget:echo(widget.avatarText, "nocolor")
    return widget
end

local function deleteWidgets(widgets)
    for _, widget in ipairs(widgets) do
        avatarUI.unregisterStyledWidget(widget)
        widget:delete()
    end
    for index = #widgets, 1, -1 do
        widgets[index] = nil
    end
end

function manager:raisePanelContents()
    if not self.panel then
        return
    end

    self.panel:raiseAll()

    for _, key in ipairs({
        "frameTop", "frameBottom", "frameLeft", "frameRight"
    }) do
        local widget = self.panelWidgets[key]
        if widget then
            widget:raise()
        end
    end
end

local function normalize(value)
    return tostring(value or ""):lower()
end

local function displayLocation(row)
    local path = tostring(row.location_path or "")
    if path == "Inventory" then
        return "Inventory"
    end

    path = path:gsub("^Inventory%s*>%s*", "")
    if path == "" then
        return "Unknown location"
    end
    return path
end

local function groupItems(rows)
    local grouped = {}

    for _, row in ipairs(rows or {}) do
        local name = tostring(row.item_name or "Unknown item")
        local key = normalize(name)
        local item = grouped[key]
        if not item then
            item = { name = name, count = 0, characters = {} }
            grouped[key] = item
        end

        local characterName = tostring(row.char_name or "Unknown character")
        local characterKey = normalize(characterName)
        local character = item.characters[characterKey]
        if not character then
            character = { name = characterName, locations = {} }
            item.characters[characterKey] = character
        end

        local location = displayLocation(row)
        local locationKey = normalize(location)
        local locationEntry = character.locations[locationKey]
        if not locationEntry then
            locationEntry = { name = location, count = 0 }
            character.locations[locationKey] = locationEntry
        end

        item.count = item.count + 1
        locationEntry.count = locationEntry.count + 1
    end

    local result = {}
    for _, item in pairs(grouped) do
        table.insert(result, item)
    end
    table.sort(result, function(a, b)
        return normalize(a.name) < normalize(b.name)
    end)
    return result
end

local function sortedValues(map)
    local result = {}
    for _, value in pairs(map) do
        table.insert(result, value)
    end
    table.sort(result, function(a, b)
        return normalize(a.name) < normalize(b.name)
    end)
    return result
end

function manager:createPanel()
    if self.panel then
        return
    end

    self.panelWidgets = {}
    self.panel = Geyser.Container:new({
        name = "inventory_manager_panel",
        x = "8%", y = "10%", width = "84%", height = "80%"
    })

    self.panelWidgets.background = panelLabel(
        "background", self.panel, 0, 0, "100%", "100%", "", "panel"
    )
    self.panelWidgets.header = panelLabel(
        "header", self.panel, 0, 0, "100%", 34,
        "Inventory Manager", "module_header"
    )
    self.panelWidgets.close = panelLabel(
        "close", self.panel, "92%", 0, "8%", 34,
        "Close", "module_background"
    )
    self.panelWidgets.close:setClickCallback(function()
        self:closePanel()
    end)

    self.panelWidgets.scan = panelLabel(
        "scan_button", self.panel, "1%", 44, "9%", 30,
        "Scan", "module_indicator"
    )
    self.panelWidgets.scan:setClickCallback(function()
        self:startScan()
    end)

    self.panelWidgets.list = panelLabel(
        "list_button", self.panel, "11%", 44, "9%", 30,
        "List", "module_indicator"
    )
    self.panelWidgets.list:setClickCallback(function()
        self:getItems()
    end)

    self.searchInput = Geyser.CommandLine:new({
        name = "inventory_manager_search_input",
        x = "21%", y = 44, width = "51%", height = 30
    }, self.panel)
    avatarUI.setWidgetStyle(self.searchInput, "module_background")
    self.searchInput:setAction(function()
        self:searchPanelItems()
    end)

    self.panelWidgets.search = panelLabel(
        "search_button", self.panel, "73%", 44, "10%", 30,
        "Search", "module_indicator"
    )
    self.panelWidgets.search:setClickCallback(function()
        self:searchPanelItems()
    end)

    self.panelWidgets.status = panelLabel(
        "status", self.panel, "1%", 80, "66%", 23,
        "Choose a view or search for an item.", "text_secondary"
    )
    self.panelWidgets.typesHeader = panelLabel(
        "types_header", self.panel, "69%", 80, "30%", 23,
        "Item types", "module_subtitle"
    )

    self.panelWidgets.resultsBackground = panelLabel(
        "results_background", self.panel,
        "1%", 106, "66%", "-30", "", "panel"
    )
    self.panelWidgets.typesBackground = panelLabel(
        "types_background", self.panel,
        "69%", 106, "30%", "-30", "", "panel"
    )

    self.resultsScroll = Geyser.ScrollBox:new({
        name = "inventory_manager_results_scroll",
        x = "1%", y = 106, width = "66%", height = "-30"
    }, self.panel)
    self.typesScroll = Geyser.ScrollBox:new({
        name = "inventory_manager_types_scroll",
        x = "69%", y = 106, width = "30%", height = "-30"
    }, self.panel)

    self.panelWidgets.frameTop = panelLabel(
        "frame_top", self.panel, 0, 0, "100%", 2, "", "border"
    )
    self.panelWidgets.frameBottom = panelLabel(
        "frame_bottom", self.panel, 0, "-2", "100%", 2, "", "border"
    )
    self.panelWidgets.frameLeft = panelLabel(
        "frame_left", self.panel, 0, 0, 2, "100%", "", "border"
    )
    self.panelWidgets.frameRight = panelLabel(
        "frame_right", self.panel, "-2", 0, 2, "100%", "", "border"
    )

    if avatarUI.registerThemeRefresher then
        avatarUI.registerThemeRefresher("inventory_manager", function()
            if self.panel and self.panelOpen then
                self:renderCurrentView()
            end
        end)
    end
end

function manager:openPanel()
    self:createPanel()
    self.panelOpen = true
    self.panel:show()
    self:raisePanelContents()
    self:getItems()
end

function manager:closePanel()
    self.panelOpen = false
    if self.panel then
        self.panel:hide()
    end
end

function manager:writePanel(text)
    if self.panelWidgets and self.panelWidgets.status then
        self.panelWidgets.status.avatarText = tostring(text or "")
        self.panelWidgets.status:echo(self.panelWidgets.status.avatarText, "nocolor")
    end
end

function manager:searchPanelItems()
    local query = self.searchInput and self.searchInput:getText() or ""
    query = tostring(query):match("^%s*(.-)%s*$") or ""
    if query == "" then
        self:writePanel("Enter an item name or part of a name to search.")
        return
    end

    self:findItems(query)
end

function manager:resetResultsScrollBox()
    if self.resultsScroll then
        self.resultsScroll:delete()
    end

    self.resultsScroll = Geyser.ScrollBox:new({
        name = "inventory_manager_results_scroll",
        x = "1%", y = 106, width = "66%", height = "-30"
    }, self.panel)
end

function manager:renderTypeButtons()
    if not self.typesScroll or not self.items then
        return
    end

    deleteWidgets(self.typeWidgets)
    self.typesScroll:delete()
    self.typesScroll = Geyser.ScrollBox:new({
        name = "inventory_manager_types_scroll",
        x = "69%", y = 106, width = "30%", height = "-30"
    }, self.panel)

    local rows = db:fetch(self.items) or {}
    local types = {}
    for _, row in ipairs(rows) do
        local itemType = tostring(row.item_type or ""):match("^%s*(.-)%s*$")
        local key = normalize(itemType)
        if itemType ~= "" and not types[key] then
            types[key] = itemType
        end
    end

    local names = {}
    for _, itemType in pairs(types) do
        table.insert(names, itemType)
    end
    table.sort(names, function(a, b)
        return normalize(a) < normalize(b)
    end)

    local compactLabels = {
        ["perfect gemstone"] = "perfect gem",
        ["poisoned weapon"] = "poison weapon"
    }
    local buttons = { { key = "all", label = "All items" } }
    for _, itemType in ipairs(names) do
        table.insert(buttons, {
            key = "type_" .. itemType:gsub("[^%w_%-]", "_"),
            label = compactLabels[normalize(itemType)] or itemType,
            itemType = itemType
        })
    end

    for index, definition in ipairs(buttons) do
        local selectedType = definition.itemType
        local column = (index - 1) % 2
        local row = math.floor((index - 1) / 2)
        local button = panelLabel(
            "type_filter_" .. definition.key,
            self.typesScroll,
            column == 0 and 0 or "50%",
            row * 24,
            "50%",
            24,
            definition.label,
            "module_indicator"
        )
        button:setClickCallback(function()
            if selectedType then
                self:findTypeItems(selectedType)
            else
                self:showAllItems()
            end
        end)
        table.insert(self.typeWidgets, button)
    end
end

function manager:renderItemRows(rows, heading)
    if not self.panel then
        self:createPanel()
    end

    self.panelOpen = true
    self.panel:show()

    deleteWidgets(self.resultWidgets)
    self:resetResultsScrollBox()
    self:writePanel(tostring(heading) .. " - " .. #(rows or {}) .. " records")
    self:renderTypeButtons()

    local grouped = groupItems(rows)
    local rowIndex = 0

    local function addRow(key, text, rowY, rowHeight, style, x, width)
        rowIndex = rowIndex + 1
        local widget = panelLabel(
            "result_" .. rowIndex .. "_" .. key,
            self.resultsScroll,
            x or 5,
            rowY,
            width or "-10",
            rowHeight,
            text,
            style
        )
        table.insert(self.resultWidgets, widget)
    end

    if #grouped == 0 then
        addRow("empty", "No matching items found.", 4, 24, "text_secondary")
        self:raisePanelContents()
        return
    end

    local columnY = { 4, 4 }
    for itemIndex, item in ipairs(grouped) do
        local column = ((itemIndex - 1) % 2) + 1
        local itemX = column == 1 and 5 or "51%"
        local itemWidth = "47%"
        local y = columnY[column]

        addRow(
            "item_" .. itemIndex,
            item.name .. "  (" .. item.count .. ")",
            y,
            22,
            "module_subtitle",
            itemX,
            itemWidth
        )
        y = y + 23

        local characters = sortedValues(item.characters)
        for characterIndex, character in ipairs(characters) do
            addRow(
                "character_" .. itemIndex .. "_" .. characterIndex,
                "  " .. character.name,
                y,
                17,
                "text_primary",
                itemX,
                itemWidth
            )
            y = y + 18

            local locations = sortedValues(character.locations)
            table.sort(locations, function(a, b)
                if a.name == b.name then return false end
                if a.name == "Inventory" then return true end
                if b.name == "Inventory" then return false end
                return normalize(a.name) < normalize(b.name)
            end)
            for locationIndex, location in ipairs(locations) do
                addRow(
                    "location_" .. itemIndex .. "_" .. characterIndex
                        .. "_" .. locationIndex,
                    "    " .. location.name .. "  x " .. location.count,
                    y,
                    16,
                    "text_secondary",
                    itemX,
                    itemWidth
                )
                y = y + 16
            end
            y = y + 2
        end
        columnY[column] = y + 4
    end

    self:raisePanelContents()
end

function manager:renderCurrentView()
    local view = self.panelView or { kind = "character" }
    if view.kind == "search" then
        self:findItems(view.query)
    elseif view.kind == "type" then
        self:findTypeItems(view.itemType)
    elseif view.kind == "all" then
        self:showAllItems()
    else
        self:getItems(view.characterName)
    end
end

function manager:refreshPanel()
    if self.panel and self.panelOpen then
        self:renderCurrentView()
    end
end

function manager:showAllItems()
    self.panelView = { kind = "all" }
    local rows = self.items and (db:fetch(self.items) or {}) or {}
    self:renderItemRows(rows, "All characters")
    self:announce("Showing " .. #rows .. " stored items across all characters.")
    return rows
end

function manager:findTypeItems(itemType)
    itemType = tostring(itemType or "")
    if itemType == "" then
        return self:showAllItems()
    end

    self.panelView = { kind = "type", itemType = itemType }
    local allRows = self.items and (db:fetch(self.items) or {}) or {}
    local rows = {}
    for _, row in ipairs(allRows) do
        if normalize(row.item_type) == normalize(itemType) then
            table.insert(rows, row)
        end
    end

    self:renderItemRows(rows, "Type: " .. itemType)
    self:announce(
        "Found " .. #rows .. " " .. itemType .. " items across all characters."
    )
    return rows
end

function manager:initializePanel()
    if not avatarUI or not avatarUI.registerUtilityButton then
        return false, "AvatarUI Utilities is unavailable."
    end

    return avatarUI.registerUtilityButton(
        "inventory_manager",
        "Inventory",
        function() manager:openPanel() end
    )
end

local registrationAttempts = 0
local function registerInventoryUtility()
    local registered, registerError = manager:initializePanel()
    if registered then
        return
    end

    registrationAttempts = registrationAttempts + 1
    if registrationAttempts < 10 then
        tempTimer(1, registerInventoryUtility)
    else
        cecho("\n<red>[Inventory Manager] Could not register Utilities button: "
            .. tostring(registerError))
    end
end

registerInventoryUtility()
