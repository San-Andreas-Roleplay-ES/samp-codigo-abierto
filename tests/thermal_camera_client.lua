local scriptPath = 'gamemodes/features/thermal_camera/client/thermal_camera.lua'
local signalPrefix = 'THERMAL_CAMERA/1/'
local checks = 0

local function check(condition, name)
    assert(condition, name)
    checks = checks + 1
end

local function client()
    local state = {
        clock = 1000, available = true, connected = true, spawned = true, onFoot = true,
        foreground = true, x = 10, y = 20, z = 30, yaw = 0, dx = 0, dy = 0,
        inverted = false, thermal = false, night = false, privateDraws = {}, replies = {},
        cameraResets = 0, width = 1280, height = 720, boxes = {}, labels = {},
        fonts = {}, fontsCreated = 0, fontsReleased = 0
    }
    local env = setmetatable({PLAYER_PED = 7}, {__index = _G})
    env.script_name = function() end
    env.script_version = function() end
    env.wait = coroutine.yield
    env.thisScript = function() return env end
    env.isSampfuncsLoaded = function() return true end
    env.isSampAvailable = function() return state.available end
    env.sampGetGamestate = function() return state.connected and 3 or 1 end
    env.sampIsLocalPlayerSpawned = function() return state.spawned end
    env.doesCharExist = function() return state.spawned end
    env.isCharDead = function() return state.dead end
    env.isCharOnFoot = function() return state.onFoot end
    env.getGameTimer = function() return state.clock end
    env.sampTextdrawIsExists = function(i) return state.privateDraws[i] ~= nil end
    env.sampTextdrawGetString = function(i) return state.privateDraws[i] end
    env.sampSendChat = function(text) table.insert(state.replies, text) end
    env.freezeCharPosition = function(_, locked) state.frozen = locked end
    env.getCharCoordinates = function() return state.x, state.y, state.z end
    env.getCharHeading = function() return state.yaw end
    env.setCharHeading = function(_, heading) state.yaw = heading end
    env.isNightVisionActive = function() return state.night end
    env.setNightVision = function(on) state.night = on end
    env.setInfraredVision = function(on) state.thermal = on end
    env.isGameWindowForeground = function() return state.foreground end
    env.isPauseMenuActive = function() return state.paused end
    env.sampIsChatInputActive = function() return state.chat end
    env.sampIsDialogActive = function() return state.dialog end
    env.sampIsCursorActive = function() return state.cursor end
    env.sampIsScoreboardOpen = function() return state.scoreboard end
    env.isMouseUsingVerticalInversion = function() return state.inverted end
    env.getPcMouseMovement = function() return state.dx, state.dy end
    env.setFixedCameraPosition = function(x, y, z) state.camera = {x, y, z} end
    env.pointCameraAtPoint = function(x, y, z) state.target = {x, y, z} end
    env.restoreCameraJumpcut = function() state.cameraResets = state.cameraResets + 1; state.camera = nil end
    env.getScreenResolution = function() return state.width, state.height end
    env.renderCreateFont = function(_, size)
        if state.fontUnavailable then return 0 end
        state.fontsCreated = state.fontsCreated + 1
        state.fonts[state.fontsCreated] = size
        return state.fontsCreated
    end
    env.renderReleaseFont = function(font)
        assert(state.fonts[font], 'releasing an unknown font')
        state.fonts[font] = nil
        state.fontsReleased = state.fontsReleased + 1
    end
    env.renderGetFontDrawHeight = function(font) return assert(state.fonts[font]) + 3 end
    env.renderGetFontDrawTextLength = function(font, text) return math.ceil(assert(state.fonts[font]) * #text * 0.6) end
    env.renderDrawBox = function(x, y, w, h, colour)
        table.insert(state.boxes, {x = x, y = y, w = w, h = h, colour = colour})
    end
    env.renderFontDrawText = function(font, text, x, y, colour)
        state.labels[text] = {x = x, y = y, w = env.renderGetFontDrawTextLength(font, text),
            h = env.renderGetFontDrawHeight(font), alpha = math.floor(colour / 0x1000000)}
    end

    local open = loadfile(scriptPath, 't', env)
    assert(open)
    if setfenv then setfenv(open, env) end
    open()
    local running = coroutine.create(env.main)
    assert(coroutine.resume(running))
    state.frame = function(ms)
        state.clock = (state.clock + (ms or 16)) % 4294967296
        state.boxes, state.labels = {}, {}
        local ok, err = coroutine.resume(running)
        assert(ok, err)
    end
    state.walk = function()
        if not state.frozen then state.y = state.y + 1 end
    end
    state.terminate = function() env.onScriptTerminate(env) end
    return state
end

local wearer, neighbour = client(), client()
wearer.privateDraws[5] = signalPrefix .. 'wait/1'
wearer.privateDraws[2051] = 'OTHER_CAMERA/1/wait/41'
wearer.privateDraws[2048] = signalPrefix .. 'wait/0004'
wearer.privateDraws[2049] = signalPrefix .. 'wait/9999999999'
wearer.frame()
check(#wearer.replies == 0, 'global draws, unrelated devices and malformed session numbers are ignored')
wearer.privateDraws[2050] = signalPrefix .. 'view/41'
wearer.frame(450)
check(not wearer.thermal and #wearer.replies == 0, 'an unpaired view never activates the filter')
wearer.privateDraws[2050] = signalPrefix .. 'wait/41'
wearer.frame(); neighbour.frame()
check(wearer.replies[1] == '/termica visor 41' and not wearer.thermal, 'pairing acknowledges the current private ticket without opening early')
check(#neighbour.replies == 0 and not neighbour.thermal, 'the bystander never receives or acknowledges the private signal')
wearer.night = true
wearer.privateDraws[2050] = signalPrefix .. 'view/41'
wearer.frame(); neighbour.frame()
check(wearer.thermal and wearer.frozen and not wearer.night and wearer.boxes[1].w == wearer.width
    and wearer.boxes[2].y + wearer.boxes[2].h == wearer.height and wearer.boxes[3].x == 0
    and wearer.boxes[4].x + wearer.boxes[4].w == wearer.width, 'the active viewer sets native infrared and frames all four edges')
check(not neighbour.thermal and not neighbour.frozen and #neighbour.boxes == 0 and not next(neighbour.labels)
    and neighbour.fontsCreated == 0, 'nearby clients keep their own normal rendering')
local beforeYaw = wearer.yaw
wearer.dx, wearer.dy = 90, -80
wearer.frame()
check(wearer.yaw ~= beforeYaw and wearer.target[3] > wearer.camera[3], 'horizontal and vertical mouse input steer the lens')
check(wearer.labels['RUMBO 021\176 N'], 'looking right increases the clockwise compass bearing immediately')
wearer.walk()
check(wearer.x == 10 and wearer.y == 20 and wearer.z == 30, 'walking input cannot translate the frozen player while looking around')
wearer.dy = -10000; wearer.dx = 0; wearer.frame()
check(wearer.target[3] - wearer.camera[3] < 1 and wearer.target[3] - wearer.camera[3] > 0.9, 'pitch stays short of the vertical pole')
wearer.inverted = true; wearer.frame()
check(wearer.target[3] < wearer.camera[3], 'the camera honours vertical mouse inversion')
wearer.dx = 45
for _, block in ipairs({'chat', 'paused', 'dialog', 'cursor', 'scoreboard'}) do
    local yaw = wearer.yaw
    wearer[block] = true; wearer.frame()
    check(wearer.yaw == yaw, 'the mouse is released for ' .. block)
    wearer[block] = false; wearer.frame()
    check(wearer.yaw == yaw, 'refocusing does not jump after ' .. block)
end
wearer.foreground = false; beforeYaw = wearer.yaw; wearer.frame()
check(wearer.yaw == beforeYaw, 'inactive windows do not collect movement')
wearer.foreground = true
wearer.frame(1500)
check(#wearer.replies == 2 and wearer.replies[2] == '/termica visor 41', 'a live session renews its own lease')
wearer.privateDraws[2050] = nil; wearer.frame()
check(not wearer.thermal and not wearer.frozen and wearer.night and wearer.cameraResets == 1, 'removing the server signal restores the camera and prior night vision')
wearer.frame()
check(wearer.cameraResets == 1, 'an idle frame leaves the camera alone')
wearer.walk()
check(wearer.y == 21, 'the player can walk again after lowering the device')

local function start(id, player, prefix)
    prefix = prefix or signalPrefix
    player.privateDraws[2303] = prefix .. 'wait/' .. id
    player.frame(500)
    player.privateDraws[2303] = prefix .. 'view/' .. id
    player.frame()
end
local previousServer = client()
start('12', previousServer, 'LSFD/TIC/1/')
check(previousServer.thermal and previousServer.replies[1] == '/termica visor 12', 'the new viewer still opens on a 1.1 server')
previousServer.privateDraws[2303] = nil
previousServer.frame()
check(not previousServer.thermal and not previousServer.frozen, 'a legacy server can close the new viewer')
start('52', wearer)
wearer.onFoot = false; wearer.frame()
check(wearer.replies[#wearer.replies] == '/termica fin 52' and not wearer.thermal and not wearer.camera and not wearer.frozen,
    'entering a vehicle closes the local view and tells the server to unlock')
wearer.onFoot = true; wearer.frame(500)
check(not wearer.thermal, 'a stale active draw after returning on foot cannot reopen the viewer')
start('53', wearer)
wearer.connected = false; local sent = #wearer.replies; wearer.frame()
check(not wearer.thermal and not wearer.frozen and #wearer.replies == sent, 'disconnect releases the effect without sending commands to a new connection')
wearer.connected = true; start('54', wearer)
wearer.terminate()
check(not wearer.thermal and not wearer.frozen and wearer.replies[#wearer.replies] == '/termica fin 54', 'unloading the companion explicitly releases its session')
local wrapped = client()
wrapped.clock = 4294966600; start('8', wrapped)
wrapped.frame(1400)
check(#wrapped.replies == 2 and wrapped.replies[2] == '/termica visor 8' and wrapped.thermal, 'the heartbeat survives game timer wrap')

local hint = 'Mueve el rat\243n para mirar \183 /termica para salir'
local function fits(element, player)
    return element.x >= 0 and element.y >= 0 and element.x + element.w <= player.width and element.y + element.h <= player.height
end
local hud = client()
hud.width, hud.height, hud.clock = 640, 480, 4294966100
start('9', hud)
for _, screen in ipairs({{640, 480}, {1280, 720}, {3440, 1440}}) do
    hud.width, hud.height = screen[1], screen[2]
    hud.frame(0)
    for _, box in ipairs(hud.boxes) do assert(fits(box, hud), 'clipped panel or colour band') end
    for _, label in pairs(hud.labels) do assert(fits(label, hud), 'clipped text') end
    local hot, cold = hud.labels.CALIENTE, hud.labels['FR\205O']
    check(hot and cold and hot.y < cold.y and hot.x > hud.width / 2
        and math.abs(hud.labels[hint].x + hud.labels[hint].w / 2 - hud.width / 2) <= 1,
        'scale and centred hint fit at ' .. hud.width .. 'x' .. hud.height)
    local bands = {}
    for _, box in ipairs(hud.boxes) do
        if box.x > hot.x and box.y >= hot.y + hot.h and box.y + box.h <= cold.y then
            table.insert(bands, box)
        end
    end
    check(#bands == 7 and bands[1].colour == 0xFFFFE9AA and bands[#bands].colour == 0xFF344E9B
        and bands[#bands].y == bands[1].y + (#bands - 1) * bands[1].h, 'the warm-to-cool colour bands fill the labelled scale')
end
check(hud.fontsCreated == 3 and hud.fontsReleased == 2, 'resolution changes replace the font once per size')
for _, point in ipairs({{0, '000', 'N'}, {315, '045', 'NE'}, {270, '090', 'E'}, {225, '135', 'SE'},
    {180, '180', 'S'}, {135, '225', 'SO'}, {90, '270', 'O'}, {45, '315', 'NO'}, {0.3, '000', 'N'}}) do
    hud.dx = ((hud.yaw - point[1] + 180) % 360 - 180) / 0.23
    hud.frame(0)
    check(hud.labels['RUMBO ' .. point[2] .. '\176 ' .. point[3]], 'native heading maps to ' .. point[2] .. ' ' .. point[3])
end
hud.dx = 0
hud.frame(2500)
check(hud.labels[hint].alpha == 255, 'the hint stays legible through the first 2.5 seconds, including timer wrap')
hud.frame(250)
check(hud.labels[hint].alpha == 127, 'the hint fades during the last half second')
hud.frame(250)
check(not hud.labels[hint] and hud.labels.CALIENTE and hud.labels['RUMBO 000\176 N'], 'only the hint disappears after three seconds')
hud.privateDraws[2303] = nil; hud.frame()
check(not next(hud.labels) and #hud.boxes == 0 and hud.fontsCreated == hud.fontsReleased, 'closing clears the overlay and releases its font')
start('10', hud)
check(hud.labels[hint].alpha == 255, 'each new session starts with its own hint')
hud.terminate()
check(hud.fontsCreated == hud.fontsReleased, 'unloading releases the active font')
local noFont = client()
noFont.fontUnavailable = true; start('11', noFont)
check(noFont.thermal and #noFont.boxes == 4 and not next(noFont.labels), 'a font failure preserves the working thermal view')
print(('[TIC client] %d checks passed'):format(checks))
