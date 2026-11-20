local scriptPath = 'gamemodes/features/thermal_camera/client/lsfd_thermal_camera.lua'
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
        cameraResets = 0, borders = 0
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
    env.getScreenResolution = function() return 1280, 720 end
    env.renderDrawBox = function() state.borders = state.borders + 1 end

    local open = loadfile(scriptPath, 't', env)
    assert(open)
    if setfenv then setfenv(open, env) end
    open()
    local running = coroutine.create(env.main)
    assert(coroutine.resume(running))
    state.frame = function(ms)
        state.clock = (state.clock + (ms or 16)) % 4294967296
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
wearer.privateDraws[5] = 'LSFD/TIC/1/wait/1'
wearer.privateDraws[2048] = 'LSFD/TIC/1/wait/0004'
wearer.privateDraws[2049] = 'LSFD/TIC/1/wait/9999999999'
wearer.frame()
check(#wearer.replies == 0, 'global draws and malformed session numbers are ignored')
wearer.privateDraws[2050] = 'LSFD/TIC/1/view/41'
wearer.frame(450)
check(not wearer.thermal and #wearer.replies == 0, 'an unpaired view never activates the filter')
wearer.privateDraws[2050] = 'LSFD/TIC/1/wait/41'
wearer.frame(); neighbour.frame()
check(wearer.replies[1] == '/termica visor 41' and not wearer.thermal, 'pairing acknowledges the current private ticket without opening early')
check(#neighbour.replies == 0 and not neighbour.thermal, 'the bystander never receives or acknowledges the private signal')
wearer.night = true
wearer.privateDraws[2050] = 'LSFD/TIC/1/view/41'
wearer.frame(); neighbour.frame()
check(wearer.thermal and wearer.frozen and not wearer.night and wearer.borders == 4, 'the active viewer sets native infrared and frames the first-person view')
check(not neighbour.thermal and not neighbour.frozen and neighbour.borders == 0, 'nearby clients keep their own normal rendering')
local beforeYaw = wearer.yaw
wearer.dx, wearer.dy = 90, -80
wearer.frame()
check(wearer.yaw ~= beforeYaw and wearer.target[3] > wearer.camera[3], 'horizontal and vertical mouse input steer the lens')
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

local function start(id, player)
    player.privateDraws[2303] = 'LSFD/TIC/1/wait/' .. id
    player.frame(500)
    player.privateDraws[2303] = 'LSFD/TIC/1/view/' .. id
    player.frame()
end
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
print(('[TIC client] %d checks passed'):format(checks))
