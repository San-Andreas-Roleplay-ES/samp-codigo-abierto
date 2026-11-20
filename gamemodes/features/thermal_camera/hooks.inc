#include <YSI_Coding\y_hooks>

#pragma warning push
#pragma warning disable 200
hook native SetPlayerAttachedObject(playerid, index, modelid, bone, Float:fOffsetX = 0.0, Float:fOffsetY = 0.0, \
    Float:fOffsetZ = 0.0, Float:fRotX = 0.0, Float:fRotY = 0.0, Float:fRotZ = 0.0, Float:fScaleX = 1.0, \
    Float:fScaleY = 1.0, Float:fScaleZ = 1.0, materialcolor1 = 0, materialcolor2 = 0)
{
    new result = continue(playerid, index, modelid, bone, fOffsetX, fOffsetY, fOffsetZ, \
        fRotX, fRotY, fRotZ, fScaleX, fScaleY, fScaleZ, materialcolor1, materialcolor2);
    if (result) ThermalTrackAttachment(playerid, index, modelid, bone);
    return result;
}

hook native RemovePlayerAttachedObject(playerid, index)
{
    new result = continue(playerid, index);
    if (result) ThermalTrackAttachment(playerid, index, 0, 0);
    return result;
}

hook native TogglePlayerControllable(playerid, toggle)
{
    new result = continue(playerid, toggle);
    if (result && playerid >= 0 && playerid < MAX_PLAYERS)
    {
        ThermalPlayer[playerid][ThermalHostLocked] = toggle == 0;
        if (!toggle) ThermalClose(playerid);
    }
    return result;
}
#pragma warning pop

hook OnGameModeInit()
{
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++) ThermalResetPlayer(playerid);
    ThermalRegisterModel();
    ThermalTimer = SetTimer("ThermalPulse", THERMAL_TICK_MS, true);
    return 1;
}

hook OnGameModeExit()
{
    if (ThermalTimer) KillTimer(ThermalTimer);
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++)
    {
        if (!IsPlayerConnected(playerid)) continue;
        ThermalClose(playerid);
        ThermalRemoveIssued(playerid);
    }
    return 1;
}

hook OnPlayerConnect(playerid)
{
    ThermalResetPlayer(playerid);
    return 1;
}

DEFINE_HOOK_REPLACEMENT(Finished, Fin);
hook OnPlayerFinDownloading(playerid, virtualworld)
{
    #pragma unused virtualworld
    ThermalPlayer[playerid][ThermalAssetsReady] = true;
    return 1;
}

hook OnPlayerStateChange(playerid, newstate, oldstate)
{
    #pragma unused oldstate
    if (newstate != PLAYER_STATE_ONFOOT) ThermalClose(playerid);
    return 1;
}

hook OnPlayerInteriorChange(playerid, newinteriorid, oldinteriorid)
{
    if (newinteriorid != oldinteriorid) ThermalClose(playerid);
    return 1;
}

hook OnPlayerDeath(playerid, killerid, reason)
{
    #pragma unused killerid, reason
    ThermalClose(playerid);
    ThermalRemoveIssued(playerid);
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    ThermalClose(playerid);
    ThermalRemoveIssued(playerid);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    ThermalClose(playerid);
    ThermalResetPlayer(playerid);
    return 1;
}

forward ThermalPulse();
public ThermalPulse()
{
    new now = GetTickCount();
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++)
        if (ThermalPlayer[playerid][ThermalPhase] != THERMAL_IDLE) ThermalTickPlayer(playerid, now);
    return 1;
}
