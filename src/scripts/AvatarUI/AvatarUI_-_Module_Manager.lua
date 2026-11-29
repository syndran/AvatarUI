
-----------------------------------------------------------
-- AVATARUI MODULE MANAGER
-----------------------------------------------------------

avatarUI = avatarUI or {}

avatarUI.modules = avatarUI.modules or {}

-----------------------------------------------------------
-- DEFAULT MODULE METADATA
-----------------------------------------------------------

function avatarUI.createModuleMetadata(name)

    return {
        name = name,
        title = name,
        description = "No description provided.",
        version = "1.0.0",
        category = "General",

        sizing = {
            minWidth = 100,
            preferredWidth = 200,
            maxWidth = 400,

            minHeight = 60,
            preferredHeight = 150,
            maxHeight = 400
        },

        layout = {
            canScroll = false,
            canCollapse = false,
            canResize = false,

            orientations = {
                "vertical"
            }
        }
    }

end

-----------------------------------------------------------
-- VALIDATE MODULE
-----------------------------------------------------------

function avatarUI.validateModule(name, module)

    if type(module) ~= "table" then
        return false, "Module must be a table."
    end

    -- Check lifecycle functions.

    local functions = {
        "initialize",
        "requestData",
        "onGMCP",
        "measure",
        "refresh",
        "shutdown",
        "saveConfig",
        "loadConfig"
    }

    for _, functionName in ipairs(functions) do

        if module[functionName] ~= nil
            and type(module[functionName]) ~= "function" then

            return false,
                functionName .. " must be a function."

        end

    end

    -- Support legacy modules without metadata.

    if module.metadata == nil then

        module.metadata = avatarUI.createModuleMetadata(name)

        avatarUI.log(
            "Module " .. name ..
            " has no metadata. Using defaults."
        )

    end

    if type(module.metadata) ~= "table" then
        return false, "Module metadata must be a table."
    end

    local metadata = module.metadata

    -- Identity information.

    metadata.name = name
    metadata.title = metadata.title or name
    metadata.description =
        metadata.description or "No description provided."

    metadata.version = metadata.version or "1.0.0"
    metadata.category = metadata.category or "General"

    -- Validate sizing.

    if metadata.sizing == nil then

        metadata.sizing =
            avatarUI.createModuleMetadata(name).sizing

    end

    if type(metadata.sizing) ~= "table" then
        return false, "Metadata sizing must be a table."
    end

    local sizing = metadata.sizing

    local dimensions = {
        "minWidth",
        "preferredWidth",
        "maxWidth",
        "minHeight",
        "preferredHeight",
        "maxHeight"
    }

    local defaults = {
        minWidth = 100,
        preferredWidth = 200,
        maxWidth = 400,
        minHeight = 60,
        preferredHeight = 150,
        maxHeight = 400
    }

    for _, dimension in ipairs(dimensions) do

        sizing[dimension] =
            sizing[dimension] or defaults[dimension]

        if type(sizing[dimension]) ~= "number"
            or sizing[dimension] <= 0 then

            return false,
                "Invalid sizing value: " .. dimension

        end

    end

    if sizing.minWidth > sizing.preferredWidth
        or sizing.preferredWidth > sizing.maxWidth then

        return false, "Invalid width sizing order."

    end

    if sizing.minHeight > sizing.preferredHeight
        or sizing.preferredHeight > sizing.maxHeight then

        return false, "Invalid height sizing order."

    end

    -- Validate layout capabilities.

    if metadata.layout == nil then

        metadata.layout =
            avatarUI.createModuleMetadata(name).layout

    end

    if type(metadata.layout) ~= "table" then
        return false, "Metadata layout must be a table."
    end

    local layout = metadata.layout

    if layout.canScroll == nil then
        layout.canScroll = false
    end

    if layout.canCollapse == nil then
        layout.canCollapse = false
    end

    if layout.canResize == nil then
        layout.canResize = false
    end

    if type(layout.canScroll) ~= "boolean"
        or type(layout.canCollapse) ~= "boolean"
        or type(layout.canResize) ~= "boolean" then

        return false, "Layout capabilities must be boolean."

    end

    if layout.orientations == nil then
        layout.orientations = {"vertical"}
    end

    if type(layout.orientations) ~= "table"
        or #layout.orientations == 0 then

        return false, "Layout orientations must be a non-empty table."

    end

    local validOrientations = {
        vertical = true,
        horizontal = true,
        grid = true
    }

    for _, orientation in ipairs(layout.orientations) do

        if not validOrientations[orientation] then
            return false,
                "Invalid orientation: " .. tostring(orientation)
        end

    end

    -- Validate optional configuration sections.

    local sections = {
        "settings",
        "requirements",
        "capabilities",
        "defaults"
    }

    for _, section in ipairs(sections) do

        if module[section] ~= nil
            and type(module[section]) ~= "table" then

            return false,
                section .. " must be a table."

        end

    end

    return true

end

-----------------------------------------------------------
-- REGISTER MODULE
-----------------------------------------------------------

function avatarUI.registerModule(name, module)

    if not name or type(name) ~= "string" then
        avatarUI.log("Cannot register module: invalid name.")
        return false
    end

    if not module then
        avatarUI.log("Cannot register module: missing definition.")
        return false
    end

    if avatarUI.modules[name] then
        avatarUI.log("Module already registered: " .. name)
        return false
    end

    local valid, err = avatarUI.validateModule(name, module)

    if not valid then
        avatarUI.log("Module validation failed: " .. name)
        avatarUI.log(err)
        return false
    end

    module.name = name
    module.enabled = false

    avatarUI.modules[name] = module

    avatarUI.log(
        "Registered module: " ..
        module.metadata.title ..
        " v" .. module.metadata.version
    )

    return true

end

-----------------------------------------------------------
-- GET MODULE
-----------------------------------------------------------

function avatarUI.getModule(name)

    return avatarUI.modules[name]

end

-----------------------------------------------------------
-- ENABLE MODULE
-----------------------------------------------------------

function avatarUI.enableModule(name)
    local module = avatarUI.modules[name]

    if not module then
        avatarUI.log("Module not found: " .. tostring(name))
        return false
    end

    if module.enabled then return true end

    if module.initialize then
        local success, err = pcall(module.initialize, module)

        if not success then
            avatarUI.log("Module initialisation failed: " .. tostring(err))
            return false
        end
    end

    module.enabled = true

    avatarUI.config.modules = avatarUI.config.modules or {}
    avatarUI.config.modules[name] = true

    avatarUI.saveConfig()

    avatarUI.log("Enabled module: " .. name)
    return true
end

-----------------------------------------------------------
-- DISABLE MODULE
-----------------------------------------------------------

function avatarUI.disableModule(name)
    local module = avatarUI.modules[name]

    if not module then
        avatarUI.log("Module not found: " .. tostring(name))
        return false
    end

    if module.shutdown then
        local success, err = pcall(module.shutdown, module)

        if not success then
            avatarUI.log("Module shutdown failed: " .. tostring(err))
        end
    end

    module.enabled = false

    avatarUI.config.modules = avatarUI.config.modules or {}
    avatarUI.config.modules[name] = false

    avatarUI.saveConfig()

    avatarUI.log("Disabled module: " .. name)
    return true
end

-----------------------------------------------------------
-- REFRESH MODULE
-----------------------------------------------------------

function avatarUI.refreshModule(name)

    local module = avatarUI.modules[name]

    if not module or not module.enabled then
        return false
    end

    if module.refresh then

        local success, err = pcall(module.refresh, module)

        if not success then
            avatarUI.log("Module refresh failed: " .. name)
            avatarUI.log(err)
            return false
        end

    end

    return true

end

-----------------------------------------------------------
-- ENABLE ALL MODULES
-----------------------------------------------------------

function avatarUI.enableAllModules()

    for name, module in pairs(avatarUI.modules) do
        avatarUI.enableModule(name)
    end

end

-----------------------------------------------------------
-- DISABLE ALL MODULES
-----------------------------------------------------------

function avatarUI.disableAllModules()

    for name, module in pairs(avatarUI.modules) do
        avatarUI.disableModule(name)
    end

end

-----------------------------------------------------------
-- LIST MODULES
-----------------------------------------------------------

function avatarUI.listModules()

    cecho("\n<gold>--- AvatarUI Modules ---\n")

    for name, module in pairs(avatarUI.modules) do

        local metadata = module.metadata

        local status =
            module.enabled and "<green>Enabled" or "<red>Disabled"

        cecho(
            "  " .. metadata.title ..
            " (" .. name .. ")" ..
            " | " .. status ..
            " | v" .. metadata.version .. "\n"
        )

        cecho(
            "      " .. metadata.description .. "\n"
        )

        cecho(
            "      Category: " .. metadata.category .. "\n"
        )

        cecho(
            "      Preferred size: " ..
            metadata.sizing.preferredWidth .. " x " ..
            metadata.sizing.preferredHeight .. "\n"
        )

    end

    cecho("<gold>------------------------\n")

end
