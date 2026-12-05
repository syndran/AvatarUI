-----------------------------------------------------------
-- AVATAR UI DATABASE MANAGER
-----------------------------------------------------------

avatarUI.database = avatarUI.database or {}

local manager = avatarUI.database

manager.databaseName = "avataruidata"
manager.connection = manager.connection or nil
manager.registeredPackages = manager.registeredPackages or {}
manager.registeredSchemas = manager.registeredSchemas or {}

local function isValidIdentifier(value)

    return type(value) == "string"
        and value:match("^[a-z][a-z0-9_]*$") ~= nil

end

-----------------------------------------------------------
-- REGISTER PACKAGE-OWNED TABLES
-----------------------------------------------------------

function manager.registerPackage(owner, schema)

    if not isValidIdentifier(owner) then
        return false, "Database owner must be a lowercase identifier."
    end

    if type(schema) ~= "table" or next(schema) == nil then
        return false, "Package schema must define at least one table."
    end

    local prefix = owner .. "_"
    local packageTables = {}

    for tableName in pairs(manager.registeredPackages[owner] or {}) do
        packageTables[tableName] = true
    end

    for tableName, definition in pairs(schema) do

        if not isValidIdentifier(tableName)
            or tableName:sub(1, #prefix) ~= prefix then
            return false,
                "Table names must use the " .. prefix .. " prefix."
        end

        if type(definition) ~= "table" then
            return false,
                "Schema for table " .. tableName .. " must be a table."
        end

        packageTables[tableName] = true

    end

    if type(db) ~= "table" or type(db.create) ~= "function" then
        return false, "Mudlet database API is unavailable."
    end

    local combinedSchema = {}

    for registeredOwner, registeredSchema in pairs(manager.registeredSchemas) do
        if registeredOwner ~= owner then
            for tableName, definition in pairs(registeredSchema) do
                combinedSchema[tableName] = definition
            end
        end
    end

    for tableName, definition in pairs(schema) do
        combinedSchema[tableName] = definition
    end

    local success, connection = pcall(function()
        return db:create(manager.databaseName, combinedSchema)
    end)

    if not success then
        return false, tostring(connection)
    end

    if connection == nil then
        return false, "Mudlet did not return a database connection."
    end

    manager.connection = connection
    manager.registeredPackages[owner] = packageTables
    manager.registeredSchemas[owner] = schema

    if avatarUI.log then
        avatarUI.log(
            "Database schema registered for " .. owner .. "."
        )
    end

    return true, connection

end

-----------------------------------------------------------
-- GET THE SHARED DATABASE HANDLE
-----------------------------------------------------------

function manager.getDatabase()

    if not manager.connection then
        return nil, "No package has registered a database schema yet."
    end

    return manager.connection

end

-----------------------------------------------------------
-- GET A TABLE OWNED BY A REGISTERED PACKAGE
-----------------------------------------------------------

function manager.getTable(owner, tableName)

    local packageTables = manager.registeredPackages[owner]

    if not packageTables or not packageTables[tableName] then
        return nil,
            "Table is not registered to database owner "
            .. tostring(owner) .. "."
    end

    if not manager.connection then
        return nil, "The shared database is not open."
    end

    local tableReference = manager.connection[tableName]

    if not tableReference then
        return nil, "Mudlet did not expose table " .. tableName .. "."
    end

    return tableReference

end

if avatarUI.log then
    avatarUI.log("Database manager initialised.")
end

-----------------------------------------------------------
-- END AVATAR UI DATABASE MANAGER
-----------------------------------------------------------
