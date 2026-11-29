script_name('Thermal Camera')
script_version('1.2')

local legacySignalSource = 'LSFD/TIC'
local firstPrivateDraw, lastPrivateDraw = 2048, 2303
local discoveryMs, replyMs = 400, 1200
local mouseSensitivity, maxPitch = 0.23, 72
local eyeHeight, deviceOffset = 0.58, 0.38
local compassPoints = {'N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'}
local heatColours = {0xFFFFE9AA, 0xFFFFA452, 0xFFF05B51, 0xFFC34078, 0xFF85469E, 0xFF5357A9, 0xFF344E9B}
local hotText, coldText = 'CALIENTE', 'FR\205O'
local openingHint = 'Mueve el rat\243n para mirar \183 /termica para salir'
local hintDurationMs, hintFadeMs = 3000, 500
local panelColour, textColour = 0xC821282C, 0xFFF0F3EF

local signalSlot, ticket, view
local lastSearch, lastReply

local function due(now, previous, interval)
    return previous == nil or (now - previous) % 4294967296 >= interval
end

local function connected()
    return isSampAvailable() and sampGetGamestate() == 3
end

local function onFoot()
    return connected() and sampIsLocalPlayerSpawned() and doesCharExist(PLAYER_PED)
        and not isCharDead(PLAYER_PED) and isCharOnFoot(PLAYER_PED)
end

local function readSignal(slot)
    if not sampTextdrawIsExists(slot) then return end
    local text = sampTextdrawGetString(slot)
    if type(text) ~= 'string' then return end
    local source, phase, id = text:match('^([%u_/]+)/1/(%a+)/([1-9]%d*)$')
    if source ~= 'THERMAL_CAMERA' and source ~= legacySignalSource then return end
    if (phase == 'wait' or phase == 'view') and #id <= 9 then return phase, id end
end

local function findSignal(now)
    if signalSlot then
        local phase, id = readSignal(signalSlot)
        if phase then return phase, id end
        signalSlot = nil
    end
    if not due(now, lastSearch, discoveryMs) then return end
    lastSearch = now
    for slot = firstPrivateDraw, lastPrivateDraw do
        local phase, id = readSignal(slot)
        if phase then
            signalSlot = slot
            return phase, id
        end
    end
end

local function closeView(notifyServer)
    if notifyServer and ticket and connected() then sampSendChat('/termica fin ' .. ticket) end
    if view then
        if view.font then renderReleaseFont(view.font) end
        if doesCharExist(view.ped) then freezeCharPosition(view.ped, false) end
        setInfraredVision(false)
        if view.nightVision then setNightVision(true) end
        if doesCharExist(PLAYER_PED) then restoreCameraJumpcut() end
    end
    view, ticket, lastReply = nil, nil, nil
end

local function openView(now)
    local x, y, z = getCharCoordinates(PLAYER_PED)
    view = {
        ped = PLAYER_PED, x = x, y = y, z = z + eyeHeight, yaw = getCharHeading(PLAYER_PED), pitch = 0,
        trackingMouse = false, nightVision = isNightVisionActive(), openedAt = now
    }
    freezeCharPosition(view.ped, true)
    if view.nightVision then setNightVision(false) end
    setInfraredVision(true)
end

local function drawFrame(width, height, border)
    local frameColor = 0xFF222526
    renderDrawBox(0, 0, width, border, frameColor)
    renderDrawBox(0, height - border, width, border, frameColor)
    renderDrawBox(0, border, border, height - 2 * border, frameColor)
    renderDrawBox(width - border, border, border, height - 2 * border, frameColor)
end

local function bearingText(yaw)
    local degrees = math.floor((-yaw) % 360 + 0.5) % 360
    local point = compassPoints[math.floor((degrees + 22.5) / 45) % 8 + 1]
    return ('RUMBO %03d\176 %s'):format(degrees, point)
end

local function getVisorFont(width, height)
    local size = math.max(10, math.floor(math.min(width / 1280, height / 720) * 15 + 0.5))
    if size ~= view.fontSize then
        if view.font then renderReleaseFont(view.font) end
        local font = renderCreateFont('Tahoma', size, 1)
        view.font, view.fontSize = font ~= 0 and font or nil, size
    end
    return view.font
end

local function drawHeatScale(font, right, midY, lineHeight, pad)
    local labelWidth = renderGetFontDrawTextLength(font, hotText)
    local width = labelWidth + 2 * pad
    local bandHeight = math.max(5, math.floor(lineHeight * 0.8))
    local barWidth = math.max(4, math.floor(lineHeight * 0.6))
    local barHeight = #heatColours * bandHeight
    local height = barHeight + 2 * lineHeight + 4 * pad
    local left, top = right - width, math.floor(midY - height / 2)
    local barX = left + math.floor((width - barWidth) / 2)
    local barY = top + lineHeight + 2 * pad

    renderDrawBox(left, top, width, height, panelColour)
    renderFontDrawText(font, hotText, left + pad, top + pad, textColour)
    for i, colour in ipairs(heatColours) do
        renderDrawBox(barX, barY + (i - 1) * bandHeight, barWidth, bandHeight, colour)
    end
    local coldX = left + math.floor((width - renderGetFontDrawTextLength(font, coldText)) / 2)
    renderFontDrawText(font, coldText, coldX, barY + barHeight + pad, textColour)
end

local function drawVisor(now)
    local width, height = getScreenResolution()
    if width <= 0 or height <= 0 then return end
    local border = math.max(2, math.floor(math.min(width, height) * 0.018))
    drawFrame(width, height, border)
    local font = getVisorFont(width, height)
    if not font then return end
    local lineHeight = renderGetFontDrawHeight(font)
    local pad = math.max(3, math.floor(lineHeight / 3))
    local inset = border + 2 * pad
    local bearing = bearingText(view.yaw)
    renderDrawBox(inset, inset, renderGetFontDrawTextLength(font, bearing) + 2 * pad, lineHeight + 2 * pad, panelColour)
    renderFontDrawText(font, bearing, inset + pad, inset + pad, textColour)
    drawHeatScale(font, width - inset, height / 2, lineHeight, pad)

    local elapsed = (now - view.openedAt) % 4294967296
    if elapsed < hintDurationMs then
        local opacity = math.min(1, (hintDurationMs - elapsed) / hintFadeMs)
        local hintWidth = renderGetFontDrawTextLength(font, openingHint) + 2 * pad
        local x, y = math.floor((width - hintWidth) / 2), height - inset - lineHeight - 2 * pad
        local background = math.floor(200 * opacity) * 0x1000000 + panelColour % 0x1000000
        local foreground = math.floor(255 * opacity) * 0x1000000 + textColour % 0x1000000
        renderDrawBox(x, y, hintWidth, lineHeight + 2 * pad, background)
        renderFontDrawText(font, openingHint, x + pad, y + pad, foreground)
    end
end

local function updateView(now)
    local looking = isGameWindowForeground() and not isPauseMenuActive() and not sampIsChatInputActive()
        and not sampIsDialogActive() and not sampIsCursorActive() and not sampIsScoreboardOpen()
    if looking and view.trackingMouse then
        local dx, dy = getPcMouseMovement()
        view.yaw = (view.yaw - dx * mouseSensitivity) % 360
        local pitchDelta = dy * mouseSensitivity * (isMouseUsingVerticalInversion() and 1 or -1)
        view.pitch = math.max(-maxPitch, math.min(maxPitch, view.pitch + pitchDelta))
        if dx ~= 0 then setCharHeading(PLAYER_PED, view.yaw) end
    end
    view.trackingMouse = looking
    local yaw, pitch = math.rad(view.yaw), math.rad(view.pitch)
    local forwardX, forwardY = -math.sin(yaw), math.cos(yaw)
    local x, y = view.x + deviceOffset * forwardX, view.y + deviceOffset * forwardY
    setFixedCameraPosition(x, y, view.z, 0, 0, 0)
    pointCameraAtPoint(x + forwardX * math.cos(pitch), y + forwardY * math.cos(pitch), view.z + math.sin(pitch), 2)
    drawVisor(now)
end

local function updateSession(now)
    if not onFoot() then
        closeView(true)
        signalSlot, lastSearch = nil, nil
        return
    end
    local phase, id = findSignal(now)
    if ticket and (ticket ~= id or (phase == 'wait' and view)) then closeView(false) end
    if phase == 'wait' then ticket = id end
    if not ticket then return end
    if phase == 'view' then
        if not view then openView(now) end
        updateView(now)
    end
    if due(now, lastReply, replyMs) then
        sampSendChat('/termica visor ' .. ticket)
        lastReply = now
    end
end

function main()
    while true do
        wait(0)
        if isSampfuncsLoaded() and isSampAvailable() then
            updateSession(getGameTimer())
        elseif ticket then
            closeView(false)
            signalSlot, lastSearch = nil, nil
        end
    end
end

function onScriptTerminate(script)
    if script == thisScript() then closeView(true) end
end
