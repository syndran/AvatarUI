
-----------------------------------------------------------
-- AVATARUI THEME MANAGER
-----------------------------------------------------------

avatarUI = avatarUI or {}

avatarUI.styles = avatarUI.styles or {}
avatarUI.styledWidgets = avatarUI.styledWidgets or {}
avatarUI.themeRefreshers = avatarUI.themeRefreshers or {}
avatarUI.currentTheme = avatarUI.currentTheme or "default"

function avatarUI.registerThemeRefresher(key, callback)
    if type(key) ~= "string" or type(callback) ~= "function" then
        return false
    end
    avatarUI.themeRefreshers[key] = callback
    return true
end

function avatarUI.unregisterThemeRefresher(key)
    avatarUI.themeRefreshers[key] = nil
end

-----------------------------------------------------------
-- DEFAULT STYLES
-----------------------------------------------------------
avatarUI.typography = {
    fontFamily = "Arial",
    sizes = {
        title = 18,
        heading = 14,
        normal = 11,
        small = 9
    }
}

avatarUI.typographyRoles = {
    module_header = "heading",
    gauge_text = "normal",
    text_primary = "normal",
    text_secondary = "small",
    module_title = "title",
    module_subtitle = "heading",
    module_body = "normal",
    module_indicator = "normal",
    module_secondary = "small"
}




-----------------------------------------------------------
-- INITIALISE STYLES
-----------------------------------------------------------

function avatarUI.initializeThemes()

    avatarUI.styles = {}

    avatarUI.themes = avatarUI.themes or {}

    avatarUI.currentTheme = "Default"

    if not avatarUI.loadStylesheet("Default") then
        avatarUI.log("Could not initialise default theme.")
        return false
    end

    avatarUI.log("Theme manager initialised.")

    return true

end

-----------------------------------------------------------
-- GET STYLE
-----------------------------------------------------------

function avatarUI.getStyle(styleName)

    local css = avatarUI.styles[styleName] or ""

    if avatarUI.typographyRoles[styleName] then
        css = css:gsub("font%-size%s*:%s*[^;]+;", "")
        css = css:gsub("font%-family%s*:%s*[^;]+;", "")
    end

    return css

end

-----------------------------------------------------------
-- APPLY STYLE TO WIDGET
-----------------------------------------------------------

function avatarUI.setWidgetStyle(widget, styleName)

    if not widget or not styleName then
        return false
    end

    widget.avatarStyleName = styleName

    if type(widget.setStyleSheet) ~= "function" then
        avatarUI.styledWidgets[widget] = nil
        return false
    end

    avatarUI.styledWidgets[widget] = styleName

    local css = avatarUI.getStyle(styleName)

    local success, err = pcall(function()
        widget:setStyleSheet(css)
    end)

    if not success then
        avatarUI.log("Could not apply widget style: " .. tostring(err))
        return false
    end

    avatarUI.applyTypography(widget, styleName)

    return true

end

-----------------------------------------------------------
-- REMOVE WIDGET FROM THEME TRACKING
-----------------------------------------------------------

function avatarUI.unregisterStyledWidget(widget)

    if not widget then
        return false
    end

    avatarUI.styledWidgets[widget] = nil

    return true

end

-----------------------------------------------------------
-- REFRESH ALL WIDGET STYLES
-----------------------------------------------------------

function avatarUI.refreshStyles()

    local count = 0

    for widget, styleName in pairs(avatarUI.styledWidgets) do

        if widget then

            local css = avatarUI.getStyle(styleName)

            local success = pcall(function()
                widget:setStyleSheet(css)
            end)

            if success then

                avatarUI.applyTypography(widget, styleName)

                count = count + 1

            end

        end

    end

    -- Packages can redraw text-bearing UI after stylesheets change. Some Qt
    -- widgets repaint their stylesheet but do not reliably repaint Geyser text.
    for key, callback in pairs(avatarUI.themeRefreshers or {}) do
        local success, err = pcall(callback)
        if not success then
            avatarUI.log(
                "Theme refresh callback failed for " .. tostring(key)
                .. ": " .. tostring(err)
            )
        end
    end

    avatarUI.log("Refreshed " .. count .. " styled widgets.")

    return count

end

-----------------------------------------------------------
-- LOAD STYLESHEET
-----------------------------------------------------------

function avatarUI.loadStylesheet(themeName)

    themeName = themeName or "Default"

    if themeName == "" then
        themeName = "Default"
    end

    -------------------------------------------------------
    -- FIND REGISTERED THEME
    -------------------------------------------------------

    local theme = avatarUI.themes
        and avatarUI.themes[themeName]

    if not theme then
        avatarUI.log("Theme not registered: " .. themeName)
        return false
    end

    if type(theme.styles) ~= "table" then
        avatarUI.log("Invalid theme styles: " .. themeName)
        return false
    end

    -------------------------------------------------------
    -- VALIDATE STYLES
    -------------------------------------------------------

    local newStyles = {}
    local loadedCount = 0

    for name, css in pairs(theme.styles) do

        if type(name) == "string"
            and type(css) == "string" then

            newStyles[name] = css
            loadedCount = loadedCount + 1

        else

            avatarUI.log(
                "Invalid style in theme: " .. themeName
            )

        end

    end

    if loadedCount == 0 then
        avatarUI.log("Theme has no valid styles: " .. themeName)
        return false
    end

    -------------------------------------------------------
    -- APPLY THEME
    -------------------------------------------------------

    avatarUI.styles = newStyles
    avatarUI.currentTheme = themeName

    avatarUI.refreshStyles()

    avatarUI.log(
        "Loaded theme: " ..
        tostring(theme.name or themeName) ..
        " (" .. loadedCount .. " styles)"
    )

    return true

end

-----------------------------------------------------------
-- SET THEME
-----------------------------------------------------------

function avatarUI.setTheme(themeName)

    themeName = themeName or "default"

    local success = avatarUI.loadStylesheet(themeName)

    if not success then
        avatarUI.log("Theme change failed: " .. tostring(themeName))
        return false
    end

    avatarUI.config = avatarUI.config or {}
    avatarUI.config.theme = avatarUI.currentTheme

    avatarUI.saveConfig()

    avatarUI.log("Theme changed to: " .. avatarUI.currentTheme)

    return true

end

-----------------------------------------------------------
-- LIST AVAILABLE STYLES
-----------------------------------------------------------

function avatarUI.listStyles()

    cecho("\n<gold>--- AvatarUI Styles ---\n")

    for name, css in pairs(avatarUI.styles) do
        cecho("  " .. name .. "\n")
    end

    cecho("<gold>-----------------------\n")

end

-----------------------------------------------------------
-- CURRENT THEME
-----------------------------------------------------------

function avatarUI.showTheme()

    avatarUI.log("Current theme: " .. avatarUI.currentTheme)

end

-----------------------------------------------------------
-- SET FONTS
-----------------------------------------------------------
function avatarUI.setTypography(role, value)

    avatarUI.log(
        "setTypography called: role=" ..
        tostring(role) ..
        ", value=" ..
        tostring(value)
    )

    if not avatarUI.typography
        or not avatarUI.typography.sizes
        or avatarUI.typography.sizes[role] == nil then

        avatarUI.log("Unknown typography role: " .. tostring(role))
        return false

    end

    value = tonumber(value)

    if not value or value < 6 or value > 36 then
        avatarUI.log("Font size must be between 6 and 36.")
        return false
    end

    avatarUI.typography.sizes[role] = value

    avatarUI.refreshStyles()
    avatarUI.saveConfig()

    avatarUI.log(
        "Typography updated: " ..
        role .. " = " .. value .. "pt"
    )

    return true

end

function avatarUI.setFontFamily(fontName)

    if not fontName or fontName == "" then
        return false
    end

    avatarUI.typography.fontFamily = fontName

    avatarUI.refreshStyles()

    avatarUI.saveConfig()

    avatarUI.log("Font family changed to: " .. fontName)

    return true

end


function avatarUI.applyTypography(widget, styleName, roleOverride)

    if not widget then
        return false
    end

    local role = roleOverride or avatarUI.typographyRoles[styleName]

    if not role then
        return true
    end

    local typography = avatarUI.typography

    if not typography then
        return false
    end

    local fontSize = typography.sizes[role]

    if not fontSize then
        return false
    end

    local success, err = pcall(function()

        widget:setFont(typography.fontFamily)
        widget:setFontSize(fontSize)

        -- MiniConsole: update the formatting used for new text.
        if widget.echo then
            widget:echo("", nil, nil, nil, nil, fontSize)
        end

    end)

    if not success then
        avatarUI.log("Could not apply typography: " .. tostring(err))
        return false
    end

    return true

end


function avatarUI.getConfigTypographyRole(key)

    if key == "background" then
        return nil
    end

    if key == "title" then
        return "title"
    end

    if key == "theme_status" then
        return "small"
    end

    if key:find("_heading$") then
        return "heading"
    end

    return "normal"

end
-----------------------------------------------------------
-- INITIALISE
-----------------------------------------------------------

avatarUI.initializeThemes()
