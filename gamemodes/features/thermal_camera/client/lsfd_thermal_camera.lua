script_name('LSFD Thermal Camera')
script_version('1.0')

local firstPrivateDraw, lastPrivateDraw = 2048, 2303
local discoveryMs, replyMs = 400, 1200
local mouseSensitivity, maxPitch = 0.23, 72
local eyeHeight, deviceOffset = 0.58, 0.38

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
    local phase, id = text:match('^LSFD/TIC/1/(%a+)/([1-9]%d*)$')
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
        if doesCharExist(view.ped) then freezeCharPosition(view.ped, false) end
        setInfraredVision(false)
        if view.nightVision then setNightVision(true) end
        if doesCharExist(PLAYER_PED) then restoreCameraJumpcut() end
    end
    view, ticket, lastReply = nil, nil, nil
end

local function openView()
    local x, y, z = getCharCoordinates(PLAYER_PED)
    view = {
        ped = PLAYER_PED, x = x, y = y, z = z + eyeHeight, yaw = getCharHeading(PLAYER_PED), pitch = 0,
        trackingMouse = false, nightVision = isNightVisionActive()
    }
    freezeCharPosition(view.ped, true)
    if view.nightVision then setNightVision(false) end
    setInfraredVision(true)
end

local function drawFrame()
    local width, height = getScreenResolution()
    local border = math.max(2, math.floor(math.min(width, height) * 0.018))
    local frameColor = 0xFF222526
    renderDrawBox(0, 0, width, border, frameColor)
    renderDrawBox(0, height - border, width, border, frameColor)
    renderDrawBox(0, border, border, height - 2 * border, frameColor)
    renderDrawBox(width - border, border, border, height - 2 * border, frameColor)
end

local function updateView()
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
    drawFrame()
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
        if not view then openView() end
        updateView()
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
