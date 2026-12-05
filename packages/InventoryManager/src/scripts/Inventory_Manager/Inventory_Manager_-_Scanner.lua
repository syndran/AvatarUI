-----------------------------------------------------------
-- INVENTORY GMCP SCANNER
-----------------------------------------------------------

local manager = inventoryManager

manager.responseTimeout = 5
manager.commandDelay = 1
manager.maximumContainerDepth = 8
manager.excludedContainerNames = {
    ["a small wooden lockbox"] = true
}

local function itemId(item)
    if not item or item.id == nil then
        return nil
    end

    return tostring(item.id)
end

local function cleanItemName(value)

    local name = tostring(value or "")
    name = name:gsub("|%w+|", "")
    name = name:gsub("[%c]", " ")
    name = name:gsub("%s+", " ")

    return name:match("^%s*(.-)%s*$") or ""

end

local function isContainer(item)

    local itemType = tostring(item and item.type or "")
        :lower()

    return itemType == "container"
        or itemType:find("container", 1, true) ~= nil

end

local function containsItem(items, wantedId)

    for _, item in ipairs(items or {}) do
        if itemId(item) == wantedId then
            return true
        end
    end

    return false

end

function manager:announce(message)

    if avatarUI and avatarUI.config and avatarUI.config.debug then
        cecho("\n<gold>[Inventory Manager] " .. tostring(message))
    end

    if self.panelConsole then
        self.panelConsole:echo("[Inventory Manager] " .. tostring(message) .. "\n")
    end

end

function manager:markIncomplete(message)

    if self.scan then
        self.scan.complete = false
    end

    self:announce(message)

end

function manager:cancelTimer(field)

    if self[field] then
        killTimer(self[field])
        self[field] = nil
    end

end

function manager:scheduleAction(callback)

    self:cancelTimer("actionTimer")

    self.actionTimer = tempTimer(self.commandDelay, function()
        self.actionTimer = nil
        callback()
    end)

end

-----------------------------------------------------------
-- SERIALIZED GMCP ITEM LIST REQUESTS
-----------------------------------------------------------

function manager:requestItemList(location, callback)

    if self.pendingRequest then
        callback(false, nil, "another item request is pending")
        return
    end

    local request = {
        location = tostring(location),
        callback = callback
    }

    self.pendingRequest = request

    self.requestTimer = tempTimer(self.responseTimeout, function()

        if self.pendingRequest ~= request then
            return
        end

        self.pendingRequest = nil
        self.requestTimer = nil
        callback(false, nil, "GMCP response timed out")

    end)

    if request.location == "inv" then
        sendGMCP("Char.Items.Inv")
    else
        sendGMCP("Char.Items.Contents " .. request.location)
    end

end

function manager:handleItemsList()

    local request = self.pendingRequest
    local response = gmcp
        and gmcp.Char
        and gmcp.Char.Items
        and gmcp.Char.Items.List

    if not request or type(response) ~= "table" then
        return
    end

    if tostring(response.location) ~= request.location then
        return
    end

    self:cancelTimer("requestTimer")
    self.pendingRequest = nil

    if response.error ~= nil and tostring(response.error) ~= "" then
        request.callback(
            false,
            nil,
            "GMCP returned an error: " .. tostring(response.error)
        )
        return
    end

    if type(response.items) ~= "table" then
        request.callback(
            false,
            nil,
            "GMCP item list did not contain an items table"
        )
        return
    end

    request.callback(true, response.items)

end

-----------------------------------------------------------
-- BUILD A STAGED SNAPSHOT
-----------------------------------------------------------

function manager:addItem(item, locationPath, containerId)

    local id = itemId(item)
    local name = cleanItemName(item and item.name)

    if not id or name == "" then
        self:markIncomplete("An item response was missing its ID or name.")
        return
    end

    table.insert(self.scan.items, {
        updated_at = db:Timestamp("CURRENT_TIMESTAMP"),
        char_name = self.scan.characterName,
        location_path = locationPath,
        container_id = containerId or "",
        item_id = id,
        item_name = name,
        item_type = tostring(item.type or "")
    })

end

function manager:makeContainer(item, parent, depth)

    local id = itemId(item)
    local name = cleanItemName(item and item.name)

    if not id or name == "" then
        return nil
    end

    if self.excludedContainerNames[name:lower()] then
        return nil
    end

    local parentPath = parent and parent.path or "Inventory"

    return {
        id = id,
        name = name,
        path = parentPath .. " > " .. name,
        parentId = parent and parent.id or nil,
        parentName = parent and parent.name or nil,
        depth = depth or 1
    }

end

function manager:hasAmbiguousContainerName(container, siblings)

    local matching = 0

    for _, sibling in ipairs(siblings or {}) do
        if isContainer(sibling)
            and cleanItemName(sibling.name):lower() == container.name:lower() then
            matching = matching + 1
        end
    end

    return matching > 1

end

-----------------------------------------------------------
-- EXTRACT NESTED CONTAINERS, SCAN, AND RESTORE THEM
-----------------------------------------------------------

function manager:scanContainer(container, siblings, callback)

    if not self.scan or self.scan.abort then
        callback(false)
        return
    end

    if container.depth > self.maximumContainerDepth then
        self:markIncomplete(
            "Skipped a container beyond the nesting limit: " .. container.path
        )
        callback(true)
        return
    end

    if self.scan.seenContainers[container.id] then
        return callback(true)
    end

    self.scan.seenContainers[container.id] = true

    if self:hasAmbiguousContainerName(container, siblings) then
        self:markIncomplete(
            "Skipped duplicate-named nested container to avoid moving the wrong item: "
            .. container.path
        )
        callback(true)
        return
    end

    if container.parentId then

        local commandItem = cleanItemName(container.name)
        local commandParent = cleanItemName(container.parentName)

        if commandItem == "" or commandParent == ""
            or commandItem:find("[;\r\n]")
            or commandParent:find("[;\r\n]") then
            self:markIncomplete(
                "Skipped a nested container with an unsafe command name: "
                .. container.path
            )
            callback(true)
            return
        end

        self:announce("Temporarily retrieving " .. container.name .. ".")
        send("get " .. commandItem .. " from " .. commandParent)

        self:scheduleAction(function()
            self:readContainer(container, callback)
        end)
    else
        self:readContainer(container, callback)
    end

end

function manager:readContainer(container, callback)

    self:requestItemList(container.id, function(success, items, err)

        if not success then
            self:markIncomplete(
                "Could not read " .. container.name .. ": " .. tostring(err)
            )

            if container.parentId then
                self:returnContainer(container, callback, 1)
            else
                callback(true)
            end

            return
        end

        local nestedContainers = {}

        for _, item in ipairs(items) do

            self:addItem(item, container.path, container.id)

            if isContainer(item) then
                local child = self:makeContainer(
                    item,
                    container,
                    container.depth + 1
                )

                if child then
                    table.insert(nestedContainers, child)
                end
            end

        end

        local function scanChild(index)

            if index > #nestedContainers then
                if container.parentId then
                    self:returnContainer(container, callback, 1)
                else
                    callback(true)
                end

                return
            end

            local childItem = items[index]
            local child = nestedContainers[index]

            self:scanContainer(child, items, function(restored)

                if not restored then
                    self.scan.abort = true

                    if container.parentId then
                        self:returnContainer(container, function()
                            callback(false)
                        end, 1)
                    else
                        callback(false)
                    end

                    return
                end

                scanChild(index + 1)

            end)

        end

        scanChild(1)

    end)

end

function manager:returnContainer(container, callback, attempt)

    attempt = attempt or 1

    local commandItem = cleanItemName(container.name)
    local commandParent = cleanItemName(container.parentName)

    if commandItem == "" or commandParent == ""
        or commandItem:find("[;\r\n]")
        or commandParent:find("[;\r\n]") then
        self.scan.abort = true
        self:announce(
            "Could not safely restore " .. container.name
            .. " to " .. tostring(container.parentName) .. "."
        )
        callback(false)
        return
    end

    send("put " .. commandItem .. " in " .. commandParent)

    self:scheduleAction(function()

        self:requestItemList("inv", function(success, items, err)

            if success and not containsItem(items, container.id) then
                callback(true)
                return
            end

            if attempt < 2 then
                if not success then
                    self:announce(
                        "Could not verify the return of " .. container.name
                        .. "; retrying once."
                    )
                end
                self:returnContainer(container, callback, attempt + 1)
                return
            end

            self.scan.abort = true
            self.scan.complete = false
            self:announce(
                "Could not confirm that " .. container.name
                .. " was returned to " .. commandParent
                .. ". Check its location in game before scanning again."
            )
            callback(false)

        end)

    end)

end

-----------------------------------------------------------
-- COMMIT THE NEW CHARACTER SNAPSHOT
-----------------------------------------------------------

function manager:commitScan()

    local scan = self.scan
    local success, err = pcall(function()

        self.database:_begin()

        local _, deleteError = db:delete(
            self.items,
            db:eq(self.items.char_name, scan.characterName)
        )

        if deleteError then
            error(deleteError)
        end

        for _, row in ipairs(scan.items) do
            local _, addError = db:add(self.items, row)
            if addError then
                error(addError)
            end
        end

        self.database:_commit()

    end)

    if not success then
        pcall(function()
            self.database:_rollback()
        end)

        self:announce(
            "Database update failed; the previous inventory snapshot was kept: "
            .. tostring(err)
        )
        return false
    end

    self:announce(
        "Saved " .. #scan.items .. " items for "
        .. scan.characterName .. "."
    )

    return true

end

function manager:finishScan(success)

    local scan = self.scan
    if not scan then
        return
    end

    if success
        and scan.complete
        and not scan.abort
        and gmcp and gmcp.Char and gmcp.Char.Status
        and gmcp.Char.Status.character_name == scan.characterName then
        self:commitScan()
    else
        self:announce(
            "Scan was incomplete. The previous database snapshot was kept."
        )
    end

    self.scan = nil

end

-----------------------------------------------------------
-- SCAN INVENTORY AND CONTAINERS
-----------------------------------------------------------

function manager:startScan()

    if self.scan then
        self:announce("A scan is already running.")
        return false
    end

    if not self.items then
        local ready, err = self:initialize()
        if not ready then
            self:announce("Database is unavailable: " .. tostring(err))
            return false
        end
    end

    local status = gmcp
        and gmcp.Char
        and gmcp.Char.Status

    if type(status) ~= "table"
        or type(status.character_name) ~= "string" then
        self:announce("Character status is not available yet.")
        return false
    end

    self.scan = {
        characterName = status.character_name,
        items = {},
        rootContainers = {},
        seenContainers = {},
        complete = true,
        abort = false
    }

    self:announce(
        "Requesting inventory for " .. self.scan.characterName .. "."
    )

    self:requestItemList("inv", function(success, items, err)

        if not success then
            self:markIncomplete(
                "Could not read the main inventory: " .. tostring(err)
            )
            self:finishScan(false)
            return
        end

        for _, item in ipairs(items) do

            self:addItem(item, "Inventory", "")

            if isContainer(item) then
                local container = self:makeContainer(item, nil, 1)
                if container then
                    table.insert(self.scan.rootContainers, container)
                end
            end

        end

        local function scanRoot(index)

            if index > #self.scan.rootContainers then
                self:finishScan(true)
                return
            end

            local container = self.scan.rootContainers[index]
            self:announce("Reading " .. container.name .. ".")

            self:scanContainer(container, items, function(restored)
                if not restored then
                    self:finishScan(false)
                    return
                end

                scanRoot(index + 1)
            end)

        end

        scanRoot(1)

    end)

    return true

end

-----------------------------------------------------------
-- QUERY THE STORED SNAPSHOT
-----------------------------------------------------------

function manager:getItems(characterName)

    characterName = characterName
        or (gmcp and gmcp.Char and gmcp.Char.Status
            and gmcp.Char.Status.character_name)

    if not characterName then
        self:announce("No character name is available.")
        return {}
    end

    local rows = db:fetch(
        self.items,
        db:eq(self.items.char_name, characterName)
    ) or {}

    self:renderItemRows(rows, "Stored inventory for " .. characterName)

    self:announce(
        "Found " .. #rows .. " stored items for " .. characterName .. "."
    )

    return rows

end

function manager:findItems(searchText)

    if type(searchText) ~= "string" or searchText == "" then
        self:announce("Usage: invfind <item name>")
        return {}
    end

    local rows = db:fetch(
        self.items,
        db:like(self.items.item_name, "%" .. searchText .. "%")
    ) or {}

    -- Deliberately search the shared snapshot without a character predicate.
    -- Group matches by character so the owner of each item is easy to spot.
    table.sort(rows, function(a, b)
        local characterA = tostring(a.char_name or ""):lower()
        local characterB = tostring(b.char_name or ""):lower()
        if characterA == characterB then
            return tostring(a.item_name or ""):lower()
                < tostring(b.item_name or ""):lower()
        end
        return characterA < characterB
    end)

    self:renderItemRows(rows, "Search results for: " .. searchText)

    self:announce(
        "Found " .. #rows .. " matching stored items across all characters."
    )

    return rows

end

function manager:renderItemRows(rows, heading)

    if self.panelConsole then
        self.panelConsole:clear()
        self.panelConsole:echo("\n" .. tostring(heading) .. "\n")
        for _, row in ipairs(rows or {}) do
            self.panelConsole:echo(
                row.item_name .. "  [" .. row.char_name .. "]  "
                .. row.location_path .. "\n"
            )
        end
        return
    end

    cecho("\n<gold>" .. tostring(heading) .. "\n")
    for _, row in ipairs(rows or {}) do
        cecho(
            "\n<white>" .. row.item_name
            .. "  <DimGray>[" .. row.char_name .. "]  "
            .. row.location_path
        )
    end

end
