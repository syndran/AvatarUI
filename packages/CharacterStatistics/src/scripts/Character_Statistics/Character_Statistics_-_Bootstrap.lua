-----------------------------------------------------------
-- CHARACTER STATISTICS DATABASE AND LEVEL CAPTURE
-----------------------------------------------------------

characterStatistics = characterStatistics or {}

local module = characterStatistics

-- Mudlet infers numeric defaults as SQLite REAL columns. Use its INTEGER
-- timestamp marker with a NULL default for whole-number stat fields instead.
local integerColumn = function()
    return db:Timestamp(nil)
end

module.databaseOwner = "character_statistics"
module.database = nil
module.levels = nil
module.pendingLevelGains = {}
module.pendingCharacterName = nil
module.levelCaptureTimer = nil

local levelSchema = {
    character_statistics_levels = {
        level_time = db:Timestamp("CURRENT_TIMESTAMP"),
        char_name = "",
        char_race = "",
        char_class = "",
        hp_gain = integerColumn(),
        mp_gain = integerColumn(),
        mv_gain = integerColumn(),
        prac_gain = integerColumn(),
        total_hp = integerColumn(),
        total_mp = integerColumn(),
        total_mv = integerColumn(),
        total_prac = integerColumn(),
        level_gained = integerColumn(),
        sublevel_gained = integerColumn(),
        adjusted_level = integerColumn(),
        level_area = "",
        _index = { { "char_name", "adjusted_level" } }
    }
}

local function promptForAvatarUICore(message)
    local packageUrl = "https://github.com/syndran/AvatarUI/releases/latest/download/AvatarUI.mpackage"
    cecho("\n<red>[Character Statistics] " .. tostring(message) .. "\n")
    cechoLink(
        "<cyan><u>Click here to install AvatarUI core</u>",
        function()
            local success, result = pcall(installPackage, packageUrl)
            if not success or result == false then
                cecho(
                    "\n<red>[Character Statistics] Core installation failed: "
                    .. tostring(success and "Mudlet rejected the package." or result)
                )
            end
        end,
        "Install the AvatarUI core package from GitHub",
        true
    )
    cecho("\n")
end

-----------------------------------------------------------
-- LOGGING
-----------------------------------------------------------

function module:log(message)

    if avatarUI and avatarUI.log then
        avatarUI.log(
            "[Character Statistics] " .. tostring(message)
        )
    end

end

-----------------------------------------------------------
-- INITIALIZE SHARED DATABASE TABLE
-----------------------------------------------------------

function module:initialize()

    if not avatarUI or not avatarUI.database then
        return false, "AvatarUI database service is unavailable."
    end

    local registered, result = avatarUI.database.registerPackage(
        self.databaseOwner,
        levelSchema
    )

    if not registered then
        return false, tostring(result)
    end

    self.database = result

    local levels, err = avatarUI.database.getTable(
        self.databaseOwner,
        "character_statistics_levels"
    )

    if not levels then
        self.database = nil
        return false, tostring(err)
    end

    self.levels = levels
    self:log("Level capture database is ready.")

    return true

end

-----------------------------------------------------------
-- CALCULATE THE CHARACTER'S CONTINUOUS LEVEL NUMBER
-----------------------------------------------------------

function module:getAdjustedLevel(charName, level, sublevel)

    if sublevel == 999 then

        local rows = db:fetch(
            self.levels,
            db:eq(self.levels.char_name, charName)
        ) or {}

        local highest = 0

        for _, row in ipairs(rows) do
            highest = math.max(
                highest,
                tonumber(row.adjusted_level) or 0
            )
        end

        if highest == 0 then
            return 999, 999
        end

        return highest + 1, 999

    elseif sublevel == 1 and level < 51 then
        return level, level
    end

    return sublevel, sublevel

end

-----------------------------------------------------------
-- SAVE ONE LEVEL GAIN
-----------------------------------------------------------

function module:recordLevel(status, gains)

    if not self.levels then
        local initialized, err = self:initialize()
        if not initialized then
            self:log("Could not initialize database: " .. tostring(err))
            return false
        end
    end

    if type(status) ~= "table" or type(gains) ~= "table" then
        self:log("Skipped level capture because data was incomplete.")
        return false
    end

    local charName = status.character_name
    local level = tonumber(status.level)
    local sublevel = tonumber(status.sublevel)

    if type(charName) ~= "string"
        or charName == ""
        or not level
        or not sublevel then
        self:log("Skipped level capture because character status was incomplete.")
        return false
    end

    for _, field in ipairs({
        "hp_gain", "total_hp", "mp_gain", "total_mp",
        "mv_gain", "total_mv", "prac_gain", "total_prac"
    }) do
        gains[field] = tonumber(gains[field])
        if not gains[field] then
            self:log("Skipped level capture because a gain value was invalid.")
            return false
        end
    end

    local adjustedLevel, sublevelGained = self:getAdjustedLevel(
        charName,
        level,
        sublevel
    )

    local row = {
        char_name = charName,
        char_race = tostring(status.race or ""),
        char_class = tostring(status.class or ""),
        hp_gain = gains.hp_gain,
        mp_gain = gains.mp_gain,
        mv_gain = gains.mv_gain,
        prac_gain = gains.prac_gain,
        total_hp = gains.total_hp,
        total_mp = gains.total_mp,
        total_mv = gains.total_mv,
        total_prac = gains.total_prac,
        level_gained = level,
        sublevel_gained = sublevelGained,
        adjusted_level = adjustedLevel,
        level_area = tostring(status.area_name or "")
    }

    local success, result, addError = pcall(function()
        return db:add(self.levels, row)
    end)

    if not success or addError then
        self:log(
            "Database insert failed: "
            .. tostring(success and addError or result)
        )
        return false
    end

    self:log(
        "Saved level " .. tostring(adjustedLevel)
        .. " for " .. charName .. "."
    )

    return true, row

end

-----------------------------------------------------------
-- FLUSH A BATCH OF GAINS AFTER GMCP HAS SETTLED
-----------------------------------------------------------

function module:flushPendingLevelGains()

    local pending = self.pendingLevelGains
    local expectedCharacter = self.pendingCharacterName

    self.pendingLevelGains = {}
    self.pendingCharacterName = nil
    self.levelCaptureTimer = nil

    if #pending == 0 then
        return false
    end

    self:log(
        "Flushing " .. #pending .. " captured level gain(s) for "
        .. tostring(expectedCharacter or "unknown character") .. "."
    )

    local status = gmcp
        and gmcp.Char
        and gmcp.Char.Status

    if type(status) ~= "table" then
        self:log("Skipped level batch because GMCP status was unavailable.")
        return false
    end

    self:log(
        "GMCP status at flush: character="
        .. tostring(status.character_name)
        .. ", level=" .. tostring(status.level)
        .. ", sublevel=" .. tostring(status.sublevel)
        .. ", expected=" .. tostring(expectedCharacter) .. "."
    )

    if expectedCharacter
        and status.character_name ~= expectedCharacter then
        self:log("Skipped delayed level batch after character changed.")
        return false
    end

    local level = tonumber(status.level)
    local sublevel = tonumber(status.sublevel)

    if not level or not sublevel then
        self:log("Skipped level batch because level status was incomplete.")
        return false
    end

    local batchSize = #pending
    local isLowMortal = sublevel == 1 and level < 51
    local canCountSublevels = sublevel > 1
        and sublevel < 999
        and sublevel >= batchSize

    -- GMCP holds the final level after a multi-level burst. Assign the
    -- preceding gains to the levels/sublevels immediately before that value.
    -- At the 999 sentinel, recordLevel advances AdjustedLevel from the
    -- database maximum for each row instead.
    for index, gains in ipairs(pending) do

        local rowStatus = {}
        for key, value in pairs(status) do
            rowStatus[key] = value
        end

        if isLowMortal then
            rowStatus.level = level - batchSize + index
            rowStatus.sublevel = 1
        elseif canCountSublevels then
            rowStatus.sublevel = sublevel - batchSize + index
        end

        self:recordLevel(rowStatus, gains)

    end

    return true

end

-----------------------------------------------------------
-- CAPTURE TRIGGER DATA, THEN WAIT FOR UPDATED GMCP STATUS
-----------------------------------------------------------

function module:captureLevelFromTrigger(matches)

    if type(matches) ~= "table" then
        return false
    end

    local gains = {
        hp_gain = matches[2],
        total_hp = matches[3],
        mp_gain = matches[4],
        total_mp = matches[5],
        mv_gain = matches[6],
        total_mv = matches[7],
        prac_gain = matches[8],
        total_prac = matches[9]
    }

    self:log(
        "Level gain trigger matched: " .. tostring(gains.hp_gain) .. "/"
        .. tostring(gains.total_hp) .. " hp, "
        .. tostring(gains.mp_gain) .. "/" .. tostring(gains.total_mp)
        .. " m, " .. tostring(gains.mv_gain) .. "/"
        .. tostring(gains.total_mv) .. " mv, "
        .. tostring(gains.prac_gain) .. "/"
        .. tostring(gains.total_prac) .. " prac."
    )

    local statusAtTrigger = gmcp
        and gmcp.Char
        and gmcp.Char.Status

    local characterAtTrigger = type(statusAtTrigger) == "table"
        and statusAtTrigger.character_name

    self:log(
        "GMCP status at gain line: character="
        .. tostring(characterAtTrigger)
        .. ", level=" .. tostring(statusAtTrigger and statusAtTrigger.level)
        .. ", sublevel=" .. tostring(statusAtTrigger and statusAtTrigger.sublevel)
        .. "."
    )

    if #self.pendingLevelGains > 0
        and characterAtTrigger
        and self.pendingCharacterName
        and characterAtTrigger ~= self.pendingCharacterName then
        if self.levelCaptureTimer then
            killTimer(self.levelCaptureTimer)
            self.levelCaptureTimer = nil
        end
        self.pendingLevelGains = {}
        self.pendingCharacterName = nil
    end

    if #self.pendingLevelGains == 0 then
        self.pendingCharacterName = characterAtTrigger
    end

    table.insert(self.pendingLevelGains, gains)

    if self.levelCaptureTimer then
        killTimer(self.levelCaptureTimer)
    end

    self.levelCaptureTimer = tempTimer(5, function()
        module:flushPendingLevelGains()
    end)

    return true

end

-----------------------------------------------------------
-- CHECK THE CORE DEPENDENCY AND PREPARE THE SCHEMA
-----------------------------------------------------------

local initialized, initError = module:initialize()

if not initialized then
    promptForAvatarUICore(
        tostring(initError) .. " Install AvatarUI core before using this package."
    )
end
