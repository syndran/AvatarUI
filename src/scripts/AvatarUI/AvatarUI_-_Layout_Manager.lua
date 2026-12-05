
-----------------------------------------------------------
-- AVATARUI LAYOUT MANAGER
-----------------------------------------------------------

avatarUI = avatarUI or {}

avatarUI.layout = avatarUI.layout or {}

-----------------------------------------------------------
-- CALCULATE MODULE RECTANGLES
-----------------------------------------------------------



function avatarUI.calculateModuleRects()

    local moduleRects = {}
    local gap = 6

    -------------------------------------------------------
    -- GET ASSIGNED MODULES
    -------------------------------------------------------

    local function getPanelModules(panelName, panel)

        local names = {}

        for key, value in pairs(panel.modules or {}) do

            local name

            if type(value) == "string" then
                name = value
            elseif value == true then
                name = key
            end

            local module = name and avatarUI.modules[name]

            if module
                and module.enabled
                and avatarUI.moduleAllowsPanel(name, panelName) then

                table.insert(names, name)
            end

        end

        table.sort(names)
        return names
    end

    -------------------------------------------------------
    -- ALLOCATE MODULE SPACE
    -------------------------------------------------------

    local function allocate(panelName, rect, horizontal)

        local panel = avatarUI.panels[panelName]

        if not panel or not panel.enabled or not rect then
            return
        end

        local names = getPanelModules(panelName, panel)

        if #names == 0 then return end

        local available

        if horizontal then
            available = rect.width - gap * (#names - 1)
        else
            available = rect.height - gap * (#names - 1)
        end

        if available <= 0 then return end

        local sizes = {}
        local minimums = {}
        local maximums = {}
        local total = 0

        ---------------------------------------------------
        -- INITIAL PREFERRED SIZES
        ---------------------------------------------------

        for i, name in ipairs(names) do

            local module = avatarUI.modules[name]
            local sizing = module.metadata
                and module.metadata.sizing or {}

            local preferred
            local minimum
            local maximum

            if horizontal then
                preferred = sizing.preferredWidth or 200
                minimum = sizing.minWidth or 100
                maximum = sizing.maxWidth or 2000
            else
                preferred = sizing.preferredHeight or 200
                minimum = sizing.minHeight or 80
                maximum = sizing.maxHeight or 900
            end

            minimum = math.max(1, minimum)
            maximum = math.max(minimum, maximum)

            preferred = math.max(
                minimum,
                math.min(maximum, preferred)
            )

            sizes[i] = preferred
            minimums[i] = minimum
            maximums[i] = maximum

            total = total + preferred
        end

        ---------------------------------------------------
        -- SHRINK IF REQUIRED
        ---------------------------------------------------

        if total > available then

            local deficit = total - available
            local reducible = 0

            for i = 1, #names do
                reducible = reducible +
                    (sizes[i] - minimums[i])
            end

            if reducible > 0 then

                local reduction = math.min(deficit, reducible)

                for i = 1, #names do

                    local capacity = sizes[i] - minimums[i]

                    if capacity > 0 then
                        sizes[i] = sizes[i] -
                            reduction * (capacity / reducible)
                    end

                end

            end

        ---------------------------------------------------
        -- EXPAND INTO UNUSED SPACE
        ---------------------------------------------------

        elseif total < available then

            local remaining = available - total
            local expandable = {}

            for i = 1, #names do
                if sizes[i] < maximums[i] then
                    table.insert(expandable, i)
                end
            end

            while remaining > 0 and #expandable > 0 do

                local share = remaining / #expandable
                local nextExpandable = {}
                local distributed = 0

                for _, i in ipairs(expandable) do

                    local capacity = maximums[i] - sizes[i]
                    local amount = math.min(share, capacity)

                    sizes[i] = sizes[i] + amount
                    distributed = distributed + amount

                    if sizes[i] < maximums[i] then
                        table.insert(nextExpandable, i)
                    end

                end

                remaining = remaining - distributed
                expandable = nextExpandable

                if distributed <= 0 then
                    break
                end

            end

        end

        ---------------------------------------------------
        -- CREATE MODULE RECTANGLES
        ---------------------------------------------------

        local offset = 0

        for i, name in ipairs(names) do

            local size = math.floor(sizes[i])
            local moduleRect

            if horizontal then

                moduleRect = {
                    x = rect.x + offset,
                    y = rect.y,
                    width = size,
                    height = rect.height
                }

            else

                moduleRect = {
                    x = rect.x,
                    y = rect.y + offset,
                    width = rect.width,
                    height = size
                }

            end

            moduleRects[name] = moduleRect
            offset = offset + size + gap

        end

    end

    -------------------------------------------------------
    -- ALLOCATE ALL FOUR PANELS
    -------------------------------------------------------

    local leftRect = avatarUI.layout.panels.left
    local utilityRect = avatarUI.layout.utilities
    if leftRect and utilityRect then
        leftRect = {
            x = leftRect.x,
            y = leftRect.y + utilityRect.height,
            width = leftRect.width,
            height = math.max(0, leftRect.height - utilityRect.height)
        }
    end

    allocate("left", leftRect, false)
    allocate("right", avatarUI.layout.panels.right, false)
    allocate("top", avatarUI.layout.panels.top, true)
    allocate("bottom", avatarUI.layout.panels.bottom, true)

    avatarUI.layout.moduleRects = moduleRects

    return true

end


-----------------------------------------------------------
-- CALCULATE SCREEN GEOMETRY
-----------------------------------------------------------

function avatarUI.calculateLayout()

    local screenWidth, screenHeight = getMainWindowSize()

    local left = avatarUI.panels.left
    local right = avatarUI.panels.right
    local top = avatarUI.panels.top
    local bottom = avatarUI.panels.bottom

    if not left or not right or not top or not bottom then
        avatarUI.log("Cannot calculate layout: panels not initialised.")
        return false
    end

    local leftWidth = left.enabled and left.width or 0
    local rightWidth = right.enabled and right.width or 0
    local topHeight = top.enabled and top.height or 0
    local bottomHeight = bottom.enabled and bottom.height or 0

    if leftWidth + rightWidth >= screenWidth then
        avatarUI.log("Panel widths exceed available screen width.")
        return false
    end

    if topHeight + bottomHeight >= screenHeight then
        avatarUI.log("Panel heights exceed available screen height.")
        return false
    end

    local contentWidth = screenWidth - leftWidth - rightWidth
    local contentHeight = screenHeight - topHeight - bottomHeight
    local utilityHeight = leftWidth > 0
        and avatarUI.getUtilitiesDockHeight
        and avatarUI.getUtilitiesDockHeight()
        or 0

    -------------------------------------------------------
    -- STORE PANEL LAYOUT
    -------------------------------------------------------

    avatarUI.layout = {

        screen = {
            x = 0,
            y = 0,
            width = screenWidth,
            height = screenHeight
        },

        panels = {

            left = {
                x = 0,
                y = topHeight,
                width = leftWidth,
                height = contentHeight
            },

            right = {
                x = screenWidth - rightWidth,
                y = topHeight,
                width = rightWidth,
                height = contentHeight
            },

            top = {
                x = 0,
                y = 0,
                width = screenWidth,
                height = topHeight
            },

            bottom = {
                x = 0,
                y = screenHeight - bottomHeight,
                width = screenWidth,
                height = bottomHeight
            }
        },

        output = {
            x = leftWidth,
            y = topHeight,
            width = contentWidth,
            height = contentHeight
        },

        utilities = {
            x = 0,
            y = topHeight,
            width = leftWidth,
            height = math.min(contentHeight, utilityHeight)
        },

        moduleRects = {}
    }

    -------------------------------------------------------
    -- ALLOCATE MODULE SPACE
    -------------------------------------------------------

    avatarUI.calculateModuleRects()

    avatarUI.refreshPanelContainers()

    return true
end

-----------------------------------------------------------
-- APPLY MUDLET BORDERS
-----------------------------------------------------------


function avatarUI.applyLayout()

    if not avatarUI.calculateLayout() then
        return false
    end

    local panels = avatarUI.panels

    local left = panels.left.enabled and panels.left.width or 0
    local right = panels.right.enabled and panels.right.width or 0
    local top = panels.top.enabled and panels.top.height or 0
    local bottom = panels.bottom.enabled and panels.bottom.height or 0

    -------------------------------------------------------
    -- RESERVE SPACE FOR PANELS
    -------------------------------------------------------

    setBorderSizes(top, right, bottom, left)

    -------------------------------------------------------
    -- UPDATE PANEL BACKGROUNDS
    -------------------------------------------------------

    avatarUI.refreshPanelContainers()

    avatarUI.lowerPanelBackgrounds()

    -------------------------------------------------------
    -- REFRESH MODULES
    -------------------------------------------------------

    avatarUI.refreshEnabledModules()

    if avatarUI.refreshUtilities then
        avatarUI.refreshUtilities()
    end

    -------------------------------------------------------
    -- RESTORE CONFIGURATION PANEL STACKING
    -------------------------------------------------------

    if avatarUI.configPanel and avatarUI.configPanel.visible then
        avatarUI.refreshConfigPanel()
    end

    avatarUI.log("Layout applied.")

    return true

end

-----------------------------------------------------------
-- RESET MUDLET BORDERS
-----------------------------------------------------------

function avatarUI.resetLayout()

    setBorderSizes(0, 0, 0, 0)

    avatarUI.log("Layout borders reset.")

end

-----------------------------------------------------------
-- DISPLAY LAYOUT
-----------------------------------------------------------

function avatarUI.showLayout()

    if not avatarUI.layout.screen then
        avatarUI.log("Layout has not been calculated.")
        return
    end

    local function showRectangle(name, rect)

        cecho(
            string.format(
                "  %-8s X: %4d | Y: %4d | Width: %4d | Height: %4d\n",
                name,
                rect.x,
                rect.y,
                rect.width,
                rect.height
            )
        )

    end

    cecho("\n<gold>--- AvatarUI Layout ---\n")

    showRectangle("Screen", avatarUI.layout.screen)

    showRectangle("Left", avatarUI.layout.panels.left)
    showRectangle("Right", avatarUI.layout.panels.right)
    showRectangle("Top", avatarUI.layout.panels.top)
    showRectangle("Bottom", avatarUI.layout.panels.bottom)

    cecho("\n<green>Central Output Area\n")

    showRectangle("Output", avatarUI.layout.output)

    cecho("<gold>-----------------------\n")

end

function avatarUI.refreshEnabledModules()
    for name, module in pairs(avatarUI.modules) do
        if module.enabled and module.refresh then
            local success, err = pcall(module.refresh, module)

            if not success then
                avatarUI.log(
                    "Module refresh failed (" ..
                    name .. "): " .. tostring(err)
                )
            end
        end
    end
end


-----------------------------------------------------------
-- WINDOW RESIZE HANDLER
-----------------------------------------------------------

function avatarUI.handleWindowResize()

    if avatarUI._handlingResize then return end
    if not avatarUI.panels or not avatarUI.panels.left then return end

    avatarUI._handlingResize = true

    local success, err = pcall(function()

        -- Recalculate all four panels.
        avatarUI.applyLayout()

        -- Reposition configuration window if open.
        if avatarUI.configPanel
            and avatarUI.configPanel.visible then

            avatarUI.refreshConfigPanel()

        end

    end)

    avatarUI._handlingResize = false

    if not success then
        avatarUI.log("Resize failed: " .. tostring(err))
    end

end

-- Prevent duplicate event handlers when scripts reload.
if avatarUI.resizeEventHandler then
    killAnonymousEventHandler(avatarUI.resizeEventHandler)
end

avatarUI.resizeEventHandler =
    registerAnonymousEventHandler(
        "sysWindowResizeEvent",
        function()
            avatarUI.handleWindowResize()
        end
    )
