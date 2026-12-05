-----------------------------------------------------------
-- INVENTORY MANAGER DATABASE AND GMCP SETUP
-----------------------------------------------------------

inventoryManager = inventoryManager or {}

local manager = inventoryManager

manager.databaseOwner = "inventory_manager"
manager.database = nil
manager.items = nil
manager.scan = nil
manager.pendingRequest = nil
manager.handlers = manager.handlers or {}

local inventorySchema = {
    inventory_manager_items = {
        updated_at = db:Timestamp("CURRENT_TIMESTAMP"),
        char_name = "",
        location_path = "",
        container_id = "",
        item_id = "",
        item_name = "",
        item_type = "",
        _index = {
            { "char_name", "item_id" }
        }
    }
}

local function promptForAvatarUICore(message)
    local packageUrl = "https://github.com/syndran/AvatarUI/releases/latest/download/AvatarUI.mpackage"
    cecho("\n<red>[Inventory Manager] " .. tostring(message) .. "\n")
    cechoLink(
        "<cyan><u>Click here to install AvatarUI core</u>",
        function()
            local success, result = pcall(installPackage, packageUrl)
            if not success or result == false then
                cecho(
                    "\n<red>[Inventory Manager] Core installation failed: "
                    .. tostring(success and "Mudlet rejected the package." or result)
                )
            end
        end,
        "Install the AvatarUI core package from GitHub",
        true
    )
    cecho("\n")
end

function manager:initialize()

    if not avatarUI or not avatarUI.database then
        return false, "AvatarUI database service is unavailable."
    end

    local registered, result = avatarUI.database.registerPackage(
        self.databaseOwner,
        inventorySchema
    )

    if not registered then
        return false, tostring(result)
    end

    self.database = result

    local itemTable, err = avatarUI.database.getTable(
        self.databaseOwner,
        "inventory_manager_items"
    )

    if not itemTable then
        self.database = nil
        return false, tostring(err)
    end

    self.items = itemTable

    if self.handlers.items then
        killAnonymousEventHandler(self.handlers.items)
    end

    self.handlers.items = registerAnonymousEventHandler(
        "gmcp.Char.Items.List",
        function()
            self:handleItemsList()
        end
    )

    return true

end

function manager:log(message)

    if avatarUI and avatarUI.log then
        avatarUI.log("[Inventory Manager] " .. tostring(message))
    end

end

local initialized, initError = manager:initialize()

if not initialized then
    promptForAvatarUICore(
        tostring(initError) .. " Install AvatarUI core before using this package."
    )
end
