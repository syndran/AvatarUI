
avatarUI.gauges = avatarUI.gauges or {}

--------------------------------------------------
-- Formatting
--------------------------------------------------

function avatarUI.formatGaugeNumber(value)
    value = tonumber(value) or 0
    return string.format("%.0f", value)
end

--------------------------------------------------
-- Apply gauge theme
--------------------------------------------------

function avatarUI.applyGaugeStyle(gauge)
    if not gauge then return false end

    avatarUI.setWidgetStyle(
        gauge.front,
        gauge.avatarFillStyle
    )

    avatarUI.setWidgetStyle(
        gauge.back,
        "gauge_background"
    )

    avatarUI.setWidgetStyle(
        gauge.text,
        "gauge_text"
    )

    return true
end

--------------------------------------------------
-- Create gauge
--------------------------------------------------

function avatarUI.createGauge(name, options)
    options = options or {}

    if not name or name == "" then
        avatarUI.log("Gauge requires a name.")
        return nil
    end

    if avatarUI.gauges[name] then
        avatarUI.log("Gauge already exists: " .. name)
        return avatarUI.gauges[name]
    end

    local gauge = Geyser.Gauge:new({
    name = "avatarui_gauge_" .. name,
    x = options.x or 0,
    y = options.y or 0,
    width = options.width or 180,
    height = options.height or 24,
    orientation = options.orientation or "horizontal"
    }, options.parent)

    gauge.strict = true

    gauge.avatarName = name
    gauge.avatarLabel = options.label or name
    gauge.avatarFillStyle = options.style or "gauge_health"

    gauge:setAlignment("center")
    gauge:setBold(true)

    avatarUI.gauges[name] = gauge

    avatarUI.applyGaugeStyle(gauge)

    avatarUI.setGaugeValue(
        name,
        options.current or 0,
        options.maximum or 100
    )

    avatarUI.log("Created gauge: " .. name)

    return gauge
end

--------------------------------------------------
-- Update gauge value
--------------------------------------------------

function avatarUI.setGaugeValue(name, current, maximum, text)
    local gauge = avatarUI.gauges[name]
    if not gauge then return false end

    current = tonumber(current) or 0
    maximum = tonumber(maximum) or 0

    local displayText = text

    if not displayText then
        if maximum > 0 then
            displayText =
                gauge.avatarLabel .. "  " ..
                avatarUI.formatGaugeNumber(current) ..
                " / " ..
                avatarUI.formatGaugeNumber(maximum)
        else
            displayText = gauge.avatarLabel .. "  N/A"
        end
    end

    if maximum <= 0 then
        gauge:setValue(0, 100, displayText)
    else
        gauge:setValue(current, maximum, displayText)
    end

    return true
end

--------------------------------------------------
-- Change displayed text
--------------------------------------------------

function avatarUI.setGaugeText(name, text)
    local gauge = avatarUI.gauges[name]
    if not gauge then return false end

    gauge:setText(tostring(text or ""))
    return true
end

--------------------------------------------------
-- Change gauge position and size
--------------------------------------------------

function avatarUI.setGaugeGeometry(name, x, y, width, height)
    local gauge = avatarUI.gauges[name]
    if not gauge then return false end

    gauge:move(x, y)
    gauge:resize(width, height)

    return true
end

--------------------------------------------------
-- Change gauge fill style
--------------------------------------------------

function avatarUI.setGaugeStyle(name, styleName)
    local gauge = avatarUI.gauges[name]
    if not gauge then return false end

    gauge.avatarFillStyle = styleName
    avatarUI.applyGaugeStyle(gauge)

    return true
end

--------------------------------------------------
-- Delete gauge
--------------------------------------------------

function avatarUI.deleteGauge(name)
    local gauge = avatarUI.gauges[name]
    if not gauge then return false end

    avatarUI.unregisterStyledWidget(gauge.front)
    avatarUI.unregisterStyledWidget(gauge.back)
    avatarUI.unregisterStyledWidget(gauge.text)

    gauge:delete()

    avatarUI.gauges[name] = nil

    avatarUI.log("Deleted gauge: " .. name)

    return true
end

--------------------------------------------------
-- List gauges
--------------------------------------------------

function avatarUI.listGauges()
    cecho("\n<gold>--- AvatarUI Gauges ---\n")

    for name, gauge in pairs(avatarUI.gauges) do
        cecho(
            "  " .. name ..
            " | " .. gauge.avatarLabel ..
            " | " .. gauge.avatarFillStyle .. "\n"
        )
    end

    cecho("<gold>-----------------------\n")
end

avatarUI.log("Gauge component initialised.")
