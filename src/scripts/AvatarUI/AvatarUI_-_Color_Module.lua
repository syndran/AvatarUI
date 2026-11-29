
-----------------------------------------------------------
-- AVATAR UI COLORIZER MODULE
-----------------------------------------------------------

avatarUI = avatarUI or {}
avatarUI.colorizer = avatarUI.colorizer or {}

local module = avatarUI.colorizer

module.visual = false
-----------------------------------------------------------
-- CONFIGURATION
-----------------------------------------------------------

module.config = module.config or { intensity = "bright" }
local config = module.config

function module:saveConfig()
    return { intensity = config.intensity }
end

function module:loadConfig(saved)
    -- Read the legacy location once so existing user settings survive upgrade.
    local intensity = type(saved) == "table" and saved.intensity
        or (avatarUI.config and avatarUI.config.colorizer and avatarUI.config.colorizer.intensity)

    if intensity == "dark" or intensity == "bright" then
        config.intensity = intensity
    end
end

module.triggerIds = module.triggerIds or {}

-----------------------------------------------------------
-- COLOR DEFINITIONS
-----------------------------------------------------------

module.colors = {

    sneak       = {128, 129, 129},
    humming     = {170, 85, 255},
    demonic     = {170, 0, 0},
    glowing     = {255, 255, 0},
    magical     = {255, 85, 255},
    flying      = {85, 85, 255},
    invis       = {0, 255, 255},
    white_aura  = {255, 255, 255},
    translucent = {85, 170, 255},
    afk         = {255, 0, 0},
    hide        = {128, 129, 129},
    pristine    = {255, 255, 255},
    black_aura  = {170, 0, 0},
    pink_aura   = {255, 0, 255},
    attack      = {255, 170, 0},
    demonfire   = {85, 0, 127},
    green_aura  = {0, 170, 0},
    fine        = {255, 170, 0},
    worn        = {255, 0, 0},
    excellent   = {170, 255, 0},
    good        = {255, 255, 127},
    group_info  = {0, 170, 255},
    battered    = {255, 0, 0},
    tingles     = {170, 0, 127}

}

-----------------------------------------------------------
-- TRIGGER DEFINITIONS
-----------------------------------------------------------


module.definitions = {
    {style = "sneak", patterns = { [[\(Sneak\)]] }},
    {style = "humming", patterns = { [[\(Humming\)]] }},
    {style = "demonic", patterns = { [[\(Demonic\)]] }},
    {style = "glowing", patterns = { [[\(Glowing\)]] }},
    {style = "magical", patterns = { [[\(Magical\)]] }},
    {style = "flying", patterns = { [[\(Flying\)]] }},
    {style = "invis", patterns = { [[\(Invis\)]] }},

    {style = "white_aura", patterns = {
        [[\(White Aura\)]],
        [[\(Sharp\)]],
        [[\(Spiritlink\)]]
    }},

    {style = "translucent", patterns = { [[\(Translucent\)]] }},
    {style = "afk", patterns = { [[< AFK >]] }},
    {style = "hide", patterns = { [[\(Hide\)]] }},

    {style = "pristine", patterns = { [=[\[Pristine\s*\]]=] }},
    {style = "black_aura", patterns = { [[\(Black Aura\)]] }},
    {style = "pink_aura", patterns = { [[\(Pink Aura\)]] }},

    {style = "attack", patterns = {
        [[^Your attack.*]],
        [[^You shock.*]],
        [[^You \w+ freeze.*]],
        [[^You freeze.*]],
        [[^You \w+ shock.*]]
    }},

    {style = "demonfire", patterns = { [[\(Demonfire\)]] }},
    {style = "green_aura", patterns = { [[\(Green Aura\)]] }},

    {style = "fine", patterns = { [=[\[Fine\s*\]]=] }},
    {style = "worn", patterns = { [=[\[Worn\s*\]]=] }},
    {style = "excellent", patterns = { [=[\[Excellent\s*\]]=] }},
    {style = "good", patterns = { [=[\[Good\s*\]]=] }},
    {style = "group_info", patterns = { [=[\[GROUP INFO\]]=] }},
    {style = "battered", patterns = { [=[\[Battered\s*\]]=] }},

    {style = "tingles", patterns = {
        [[You feel more confidence in your ability with .*]],
        [[You feel a brief tingling sensation all over your body\.]]
    }}
}


-----------------------------------------------------------
-- LOGGING
-----------------------------------------------------------

function module:log(message)

    if avatarUI.log then
        avatarUI.log("[Colorizer] " .. tostring(message))
    end

end

-----------------------------------------------------------
-- THEME COLOUR
-----------------------------------------------------------

function module:getThemeColour(styleName)

    local css = avatarUI.getStyle(
        "colorizer_" .. styleName
    )

    if not css then
        return nil
    end

    local colour = css:match(
        "color%s*:%s*([^;]+)"
    )

    if not colour then
        return nil
    end

    colour = colour:match("^%s*(.-)%s*$")

    local r, g, b = colour:match(
        "rgb%s*%(%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*%)"
    )

    if r then
        return tonumber(r), tonumber(g), tonumber(b)
    end

    local hex = colour:match("^#(%x%x%x%x%x%x)$")

    if hex then
        return
            tonumber(hex:sub(1, 2), 16),
            tonumber(hex:sub(3, 4), 16),
            tonumber(hex:sub(5, 6), 16)
    end

    return nil

end

-----------------------------------------------------------
-- RESOLVE COLOUR
-----------------------------------------------------------

function module:getColour(styleName)

    local r, g, b = self:getThemeColour(styleName)

    if not r then
        local fallback = self.colors[styleName]

        if not fallback then
            return 255, 255, 255
        end

        r, g, b = fallback[1], fallback[2], fallback[3]
    end

    local intensity = config.intensity == "dark"
        and 0.70
        or 1.0

    return
        math.floor(r * intensity),
        math.floor(g * intensity),
        math.floor(b * intensity)

end

-----------------------------------------------------------
-- APPLY COLOUR
-----------------------------------------------------------

function module:applyColour(styleName)

    local r, g, b = self:getColour(styleName)

    local matched = matches and matches[1]

    if not matched or matched == "" then
        return
    end

    selectString(matched, 1)
    setFgColor(r, g, b)
    resetFormat()

    -- Preserve the original AFK script behaviour.
    if styleName == "afk" then
        fg("red")
    end

end

-----------------------------------------------------------
-- CREATE TRIGGERS
-----------------------------------------------------------

function module:createTriggers()

    self:removeTriggers()

    local count = 0

    for _, definition in ipairs(self.definitions) do

        local styleName = definition.style

        for _, pattern in ipairs(definition.patterns) do

            local id = tempRegexTrigger(
                pattern,
                function()
                    self:applyColour(styleName)
                end
            )

            if id then
                table.insert(self.triggerIds, id)
                count = count + 1
            else
                self:log(
                    "Failed to create trigger: " .. pattern
                )
            end

        end

    end

    self:log(
        "Created " .. count .. " colour triggers."
    )

end

-----------------------------------------------------------
-- REMOVE TRIGGERS
-----------------------------------------------------------

function module:removeTriggers()

    for _, id in ipairs(self.triggerIds) do

        if id then
            killTrigger(id)
        end

    end

    self.triggerIds = {}

end

-----------------------------------------------------------
-- INTENSITY
-----------------------------------------------------------

function module:setIntensity(value)

    value = tostring(value):lower()

    if value ~= "dark" and value ~= "bright" then
        return false
    end

    config.intensity = value

    avatarUI.saveConfig()

    self:log("Intensity changed to " .. value .. ".")

    return true

end

function module:toggleIntensity()

    local nextValue = config.intensity == "dark"
        and "bright"
        or "dark"

    self:setIntensity(nextValue)

end

-----------------------------------------------------------
-- LIFECYCLE
-----------------------------------------------------------

function module:initialize()

    self:log("Initialising.")

    self:createTriggers()

    self:log("Initialised.")

end

function module:refresh()

    -- Rebuild triggers to apply current theme/intensity.
    self:createTriggers()

end

function module:shutdown()

    self:log("Shutting down.")

    self:removeTriggers()

    self:log("Shut down.")

end

-----------------------------------------------------------
-- REGISTER MODULE
-----------------------------------------------------------

avatarUI.registerModule("Colorizer", module)

avatarUI.log("Colorizer module registered.")
