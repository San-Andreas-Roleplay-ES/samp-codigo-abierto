#include <a_samp>
#include <FCNPC>
#undef MAX_PLAYERS
#define MAX_PLAYERS (5)
#include <YSI_Coding\y_va>
#define CMD:%0(%1) stock TestCommand_%0(%1)
#pragma warning disable 203
#pragma warning disable 239

#include <YSI_Coding\y_hooks>
new TestMovementWrites[MAX_PLAYERS];
#pragma warning push
#pragma warning disable 200
hook native TogglePlayerControllable(playerid, toggle)
{
    if (playerid >= 0 && playerid < MAX_PLAYERS) TestMovementWrites[playerid]++;
    return continue(playerid, toggle);
}
#pragma warning pop

new TestWearer = INVALID_PLAYER_ID, TestObserver = INVALID_PLAYER_ID;
new TestLastMessage[MAX_PLAYERS][144];

stock ThermalTestSendMessage(playerid, color, const message[])
{
    format(TestLastMessage[playerid], sizeof(TestLastMessage[]), "%s", message);
    return SendClientMessage(playerid, color, message);
}
stock ThermalTestIsNPC(playerid)
{
    return playerid != TestWearer && playerid != TestObserver && IsPlayerNPC(playerid);
}
#define IsPlayerNPC ThermalTestIsNPC
#define va_SendClientMessage( ThermalTestSendMessage(
#include "features/thermal_camera/header"
#undef va_SendClientMessage
#undef IsPlayerNPC

new Checks, Failures;
stock Check(bool:passed, const description[])
{
    Checks++;
    if (!passed)
    {
        Failures++;
        printf("[TIC tests] FAIL %s", description);
    }
}

stock PressViewer(playerid)
{
    return TestCommand_termica(playerid, "");
}

stock ClientReply(playerid, ticket)
{
    new message[32];
    format(message, sizeof(message), "visor %d", ticket);
    return TestCommand_termica(playerid, message);
}

main() {}

public OnGameModeInit()
{
    SetTimer("TestThermalCamera", 100, false);
    return 1;
}

forward TestThermalCamera();
public TestThermalCamera()
{
    Check(ThermalModelReady, "the server registered both supplied RenderWare files");
    TestWearer = FCNPC_Create("TicWearer");
    TestObserver = FCNPC_Create("TicObserver");
    Check(TestWearer != INVALID_PLAYER_ID && TestObserver != INVALID_PLAYER_ID && TestWearer != TestObserver, "two independent player slots exist");
    if (TestWearer != INVALID_PLAYER_ID && TestObserver != INVALID_PLAYER_ID) TestTwoPlayers();
    printf("[TIC tests] %d checks, %d failures", Checks, Failures);
    if (!Failures) print("[TIC tests] PASS");
    SetTimer("FinishThermalTests", 60, false);
    return 1;
}

stock TestTwoPlayers()
{
    new wearer = TestWearer, observer = TestObserver;
    FCNPC_Spawn(wearer, 277, 100.0, 200.0, 10.0);
    FCNPC_Spawn(observer, 277, 101.0, 200.0, 10.0);
    new movementWrites = TestMovementWrites[wearer];
    PressViewer(wearer);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE, "empty hands cannot open the viewer");
    TestCommand_termica(wearer, "equipar");
    Check(!ThermalHasCamera(wearer), "standalone equipment waits for artwork");
    CallLocalFunction("OnPlayerFinishedDownloading", "ii", wearer, 0);
    CallLocalFunction("OnPlayerFinishedDownloading", "ii", observer, 0);
    Check(ThermalPlayer[wearer][ThermalAssetsReady], "the real download callback marks the model ready");

    SetPlayerAttachedObject(wearer, 0, THERMAL_MODEL_ID, 1);
    PressViewer(wearer);
    Check(!ThermalHasCamera(wearer) && ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE, "the same model on the torso cannot open the viewer");
    SetPlayerAttachedObject(wearer, 1, 1271, THERMAL_RIGHT_HAND);
    PressViewer(wearer);
    Check(!ThermalHasCamera(wearer), "a different handheld model cannot open the viewer");

    TestCommand_termica(wearer, "equipar");
    new issued = ThermalPlayer[wearer][ThermalIssuedSlot];
    Check(issued >= 2 && ThermalHasCamera(wearer) && IsPlayerAttachedObjectSlotUsed(wearer, issued), "standalone equipment chooses a free native attachment slot");
    TestCommand_termica(wearer, "equipar");
    Check(ThermalPlayer[wearer][ThermalIssuedSlot] == issued, "equipping twice keeps one camera");

    PressViewer(wearer);
    Check(strfind(TestLastMessage[wearer], "Abriendo el visor", true) == 0, "opening acknowledges the command immediately");
    PressViewer(wearer);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE && strfind(TestLastMessage[wearer], "Has cancelado", true) == 0,
        "a second press while waiting confirms the cancellation");
    PressViewer(wearer);
    new oldTicket = ThermalPlayer[wearer][ThermalTicket];
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_PAIRING && ThermalPlayer[wearer][ThermalSignal] != PlayerText:INVALID_TEXT_DRAW
        && ThermalPlayer[observer][ThermalSignal] == PlayerText:INVALID_TEXT_DRAW, "only the wearer receives a private pairing signal");
    Check(!ThermalPlayer[wearer][ThermalHostLocked], "a pending request leaves host movement controls free");
    ThermalTickPlayer(wearer, ThermalPlayer[wearer][ThermalLastReply] + THERMAL_PAIR_TIMEOUT_MS);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE && ThermalHasCamera(wearer), "missing client support times out without taking the item");
    Check(strfind(TestLastMessage[wearer], "MoonLoader", true) != -1, "timeout tells the wearer which loader to check");
    ClientReply(wearer, oldTicket);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE, "a delayed answer cannot revive the expired request");

    PressViewer(wearer);
    new ticket = ThermalPlayer[wearer][ThermalTicket];
    ClientReply(observer, ticket); ClientReply(wearer, oldTicket);
    TestCommand_termica(wearer, "visor -1"); TestCommand_termica(wearer, "visor 0001");
    TestCommand_termica(wearer, "visor 9999999999"); TestCommand_termica(wearer, "visor 1x");
    Check(ticket != oldTicket && ThermalPlayer[wearer][ThermalPhase] == THERMAL_PAIRING && ThermalPlayer[observer][ThermalPhase] == THERMAL_IDLE,
        "stale, malformed and other-player replies cannot authorise a view");
    ClientReply(wearer, ticket);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_VIEWING && ThermalPlayer[observer][ThermalPhase] == THERMAL_IDLE
        && IsPlayerInRangeOfPoint(wearer, THERMAL_ANCHOR_TOLERANCE, ThermalPlayer[wearer][ThermalAnchorX],
            ThermalPlayer[wearer][ThermalAnchorY], ThermalPlayer[wearer][ThermalAnchorZ]), "the server monitors the position of the viewer only");
    TestCommand_termica(wearer, "fin 0");
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_VIEWING, "a stale client close cannot end a current view");
    PressViewer(wearer);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE && TestMovementWrites[wearer] == movementWrites,
        "opening and closing the camera never writes another feature's movement lock");
    PressViewer(wearer); ClientReply(wearer, ThermalPlayer[wearer][ThermalTicket]);
    TogglePlayerControllable(wearer, 0);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE && ThermalPlayer[wearer][ThermalHostLocked]
        && ThermalPlayer[wearer][ThermalSignal] == PlayerText:INVALID_TEXT_DRAW, "an external freeze closes the view and keeps the host in control");
    PressViewer(wearer);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE, "the viewer respects an existing host freeze");
    TogglePlayerControllable(wearer, 1);

    PressViewer(wearer); ClientReply(wearer, ThermalPlayer[wearer][ThermalTicket]);
    ThermalTickPlayer(wearer, ThermalPlayer[wearer][ThermalLastReply] + THERMAL_LINK_TIMEOUT_MS);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE && !ThermalPlayer[wearer][ThermalHostLocked], "loss of the client releases the session and preserves host controls");
    PressViewer(wearer); ClientReply(wearer, ThermalPlayer[wearer][ThermalTicket]);
    SetPlayerAttachedObject(wearer, issued, 1271, THERMAL_RIGHT_HAND);
    Check(!ThermalHasCamera(wearer) && ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE, "replacing the hand object releases the viewer immediately");
    TestCommand_termica(wearer, "guardar");
    Check(IsPlayerAttachedObjectSlotUsed(wearer, issued) != 0 && IsPlayerAttachedObjectSlotUsed(wearer, 0) != 0,
        "storage preserves another system's attachments, including one reusing the original slot");

    SetPlayerAttachedObject(wearer, 3, THERMAL_MODEL_ID, THERMAL_LEFT_HAND);
    SetPlayerAttachedObject(wearer, 4, THERMAL_MODEL_ID, THERMAL_RIGHT_HAND);
    PressViewer(wearer); ClientReply(wearer, ThermalPlayer[wearer][ThermalTicket]);
    RemovePlayerAttachedObject(wearer, 4);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_VIEWING, "a camera held by the other hand still qualifies");
    RemovePlayerAttachedObject(wearer, 3);
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE, "removing the final held camera closes the view");

    TestCommand_termica(wearer, "equipar"); TestCommand_termica(observer, "equipar");
    PressViewer(wearer); PressViewer(observer);
    ClientReply(wearer, ThermalPlayer[wearer][ThermalTicket]); ClientReply(observer, ThermalPlayer[observer][ThermalTicket]);
    Check(ThermalPlayer[wearer][ThermalTicket] != ThermalPlayer[observer][ThermalTicket]
        && ThermalPlayer[observer][ThermalPhase] == THERMAL_VIEWING, "two equipped firefighters have independent sessions");
    FCNPC_SetPosition(wearer, 125.0, 200.0, 10.0); ThermalTickPlayer(wearer, GetTickCount());
    Check(ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE && ThermalPlayer[observer][ThermalPhase] == THERMAL_VIEWING,
        "a teleport closes only the displaced viewer");
    FCNPC_SetVirtualWorld(observer, 7); ThermalTickPlayer(observer, GetTickCount());
    Check(ThermalPlayer[observer][ThermalPhase] == THERMAL_IDLE, "a world change ends the session");

    PressViewer(wearer); ClientReply(wearer, ThermalPlayer[wearer][ThermalTicket]);
    TestCommand_termica(wearer, "guardar");
    Check(!ThermalHasCamera(wearer) && ThermalPlayer[wearer][ThermalPhase] == THERMAL_IDLE, "storing the issued camera closes the viewer");
    PressViewer(observer); ClientReply(observer, ThermalPlayer[observer][ThermalTicket]);
    CallLocalFunction("OnPlayerDeath", "iii", observer, INVALID_PLAYER_ID, 0);
    Check(!ThermalHasCamera(observer) && ThermalPlayer[observer][ThermalPhase] == THERMAL_IDLE, "death clears issued equipment and viewing state");
    FCNPC_Destroy(wearer); FCNPC_Destroy(observer);
    Check(!ThermalPlayer[wearer][ThermalAssetsReady] && ThermalPlayer[wearer][ThermalIssuedSlot] == THERMAL_NO_SLOT,
        "disconnection resets the player slot for its next occupant");
}

forward FinishThermalTests();
public FinishThermalTests()
{
    SendRconCommand("exit");
    return 1;
}
