-----------------------------------------------------------
-- INVENTORY MANAGER SEARCH PANEL
-----------------------------------------------------------

local manager = inventoryManager
manager.panelWidgets = manager.panelWidgets or {}

local function panelLabel(key, parent, x, y, width, height, text, style)
    local widget = Geyser.Label:new({
        name = "inventory_manager_panel_" .. key,
        x = x, y = y, width = width, height = height
    }, parent)
    avatarUI.setWidgetStyle(widget, style)
    widget:echo(text or "", "nocolor")
    return widget
end

function manager:openPanel()
    if not self.panel then
        self.panel = Geyser.Container:new({
            name = "inventory_manager_panel",
            x = "10%", y = "12%", width = "80%", height = "76%"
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
            "Close", "module_indicator"
        )
        self.panelWidgets.close:setClickCallback(function()
            self:closePanel()
        end)

        self.panelWidgets.scan = panelLabel(
            "scan_button", self.panel, "1%", 44, "10%", 30,
            "Scan", "module_indicator"
        )
        self.panelWidgets.scan:setClickCallback(function()
            self:startScan()
        end)

        self.panelWidgets.list = panelLabel(
            "list_button", self.panel, "12%", 44, "10%", 30,
            "List", "module_indicator"
        )
        self.panelWidgets.list:setClickCallback(function()
            self:getItems()
        end)

        self.searchInput = Geyser.CommandLine:new({
            name = "inventory_manager_search_input",
            x = "23%", y = 44, width = "57%", height = 30
        }, self.panel)
        avatarUI.setWidgetStyle(self.searchInput, "module_background")
        self.searchInput:setAction(function()
            self:searchPanelItems()
        end)

        self.panelWidgets.search = panelLabel(
            "search_button", self.panel, "82%", 44, "16%", 30,
            "Search", "module_indicator"
        )
        self.panelWidgets.search:setClickCallback(function()
            self:searchPanelItems()
        end)

        self.panelConsole = Geyser.MiniConsole:new({
            name = "inventory_manager_panel_console",
            x = "1%", y = 84, width = "98%", height = "84%",
            autoWrap = true,
            scrollBar = true
        }, self.panel)
        self.panelConsole:enableAutoWrap()
        avatarUI.setWidgetStyle(self.panelConsole, "module_body")
    end

    self.panel:show()
    self:writePanel("Inventory scan and search output appears here.")
    self:getItems()
    self.panel:raise()
end

function manager:closePanel()
    if self.panel then
        self.panel:hide()
    end
end

function manager:writePanel(text)
    if self.panelConsole then
        self.panelConsole:echo(tostring(text) .. "\n")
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
