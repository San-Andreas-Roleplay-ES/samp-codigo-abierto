stock ThermalResetPlayer(playerid)
{
    for (new E_THERMAL_PLAYER:i; i < E_THERMAL_PLAYER; i++) ThermalPlayer[playerid][i] = 0;
    ThermalPlayer[playerid][ThermalSignal] = PlayerText:INVALID_TEXT_DRAW;
    ThermalPlayer[playerid][ThermalIssuedSlot] = THERMAL_NO_SLOT;
}

stock bool:ThermalPosePlaying(playerid)
{
    new index = GetPlayerAnimationIndex(playerid), library[24], name[32];
    if (index <= 0) return false;
    GetAnimationName(index, library, sizeof(library), name, sizeof(name));
    return !strcmp(library, THERMAL_POSE_LIB, true) && !strcmp(name, THERMAL_POSE_NAME, true);
}

stock ThermalPreloadPose(playerid)
{
    return ApplyAnimation(playerid, THERMAL_POSE_LIB, "null", THERMAL_POSE_SPEED, 0, 0, 0, 0, 0, 0);
}

stock ThermalRaiseCamera(playerid, duration = 0)
{
    return ApplyAnimation(playerid, THERMAL_POSE_LIB, THERMAL_POSE_NAME, THERMAL_POSE_SPEED, 0, 1, 1, 1, duration, 1);
}

stock ThermalClose(playerid)
{
    new E_THERMAL_PHASE:phase = ThermalPlayer[playerid][ThermalPhase];
    if (phase == THERMAL_IDLE) return;
    ThermalPlayer[playerid][ThermalPhase] = THERMAL_IDLE;
    if (IsPlayerConnected(playerid))
    {
        PlayerTextDrawDestroy(playerid, ThermalPlayer[playerid][ThermalSignal]);
        if (phase == THERMAL_VIEWING && GetPlayerState(playerid) == PLAYER_STATE_ONFOOT
            && (ThermalPosePlaying(playerid) || GetPlayerAnimationIndex(playerid) == 0))
            ClearAnimations(playerid, 1);
    }
    ThermalPlayer[playerid][ThermalSignal] = PlayerText:INVALID_TEXT_DRAW;
}

stock ThermalFormatSignal(text[], size, const phase[], ticket, bool:legacy = false)
{
    return format(text, size, "%s%s/%d", legacy ? THERMAL_LEGACY_WIRE_PREFIX : THERMAL_WIRE_PREFIX, phase, ticket);
}

stock ThermalRequestView(playerid, now)
{
    if (!ThermalIsOnFoot(playerid))
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Debes estar a pie para usar la cámara.");
    if (!ThermalHasCamera(playerid))
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Necesitas tener la cámara térmica en la mano.");
    if (ThermalPlayer[playerid][ThermalHostLocked])
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Ahora no puedes levantar la cámara.");

    if (++ThermalLastTicket > THERMAL_MAX_TICKET) ThermalLastTicket = 1;
    new text[THERMAL_SIGNAL_SIZE];
    ThermalFormatSignal(text, sizeof(text), "wait", ThermalLastTicket);
    new PlayerText:signal = CreatePlayerTextDraw(playerid, 320.0, 220.0, text);
    if (signal == PlayerText:INVALID_TEXT_DRAW)
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "No se pudo abrir el visor. Inténtalo de nuevo.");
    PlayerTextDrawColor(playerid, signal, 0x00000000);
    PlayerTextDrawSetOutline(playerid, signal, 0);
    PlayerTextDrawSetShadow(playerid, signal, 0);
    PlayerTextDrawShow(playerid, signal);

    ThermalPlayer[playerid][ThermalSignal] = signal;
    ThermalPlayer[playerid][ThermalLegacySignal] = false;
    ThermalPlayer[playerid][ThermalTicket] = ThermalLastTicket;
    ThermalPlayer[playerid][ThermalPhase] = THERMAL_PAIRING;
    ThermalPlayer[playerid][ThermalLastReply] = now;
    ThermalPlayer[playerid][ThermalInterior] = GetPlayerInterior(playerid);
    ThermalPlayer[playerid][ThermalWorld] = GetPlayerVirtualWorld(playerid);
    ThermalPreloadPose(playerid);
    return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Abriendo el visor térmico...");
}

stock ThermalTickPlayer(playerid, now)
{
    new E_THERMAL_PHASE:phase = ThermalPlayer[playerid][ThermalPhase];
    if (phase == THERMAL_IDLE) return;
    if (!ThermalIsOnFoot(playerid) || !ThermalHasCamera(playerid)
        || GetPlayerInterior(playerid) != ThermalPlayer[playerid][ThermalInterior]
        || GetPlayerVirtualWorld(playerid) != ThermalPlayer[playerid][ThermalWorld])
    {
        ThermalClose(playerid);
        return;
    }
    new timeout = phase == THERMAL_PAIRING ? THERMAL_PAIR_TIMEOUT_MS : THERMAL_LINK_TIMEOUT_MS;
    if (now - ThermalPlayer[playerid][ThermalLastReply] >= timeout)
    {
        ThermalClose(playerid);
        if (phase == THERMAL_PAIRING)
            SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "El visor no respondió. Comprueba que MoonLoader haya cargado el complemento de la cámara térmica.");
        else SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Se perdió la conexión con el visor.");
        return;
    }
    if (phase == THERMAL_PAIRING)
    {
        if (!ThermalPlayer[playerid][ThermalLegacySignal] && now - ThermalPlayer[playerid][ThermalLastReply] >= THERMAL_LEGACY_RETRY_MS)
        {
            new text[THERMAL_SIGNAL_SIZE];
            ThermalPlayer[playerid][ThermalLegacySignal] = true;
            ThermalFormatSignal(text, sizeof(text), "wait", ThermalPlayer[playerid][ThermalTicket], true);
            PlayerTextDrawSetString(playerid, ThermalPlayer[playerid][ThermalSignal], text);
        }
        return;
    }
    if (!IsPlayerInRangeOfPoint(playerid, THERMAL_ANCHOR_TOLERANCE, ThermalPlayer[playerid][ThermalAnchorX],
        ThermalPlayer[playerid][ThermalAnchorY], ThermalPlayer[playerid][ThermalAnchorZ]))
    {
        ThermalClose(playerid);
        return;
    }
    if (ThermalPlayer[playerid][ThermalRetryPose] && now - ThermalPlayer[playerid][ThermalPoseAt] >= THERMAL_POSE_RETRY_MS)
    {
        ThermalPlayer[playerid][ThermalRetryPose] = false;
        if (!ThermalPosePlaying(playerid) && GetPlayerAnimationIndex(playerid) == ThermalPlayer[playerid][ThermalBeforePose])
            ThermalRaiseCamera(playerid);
    }
}

stock ThermalReply(playerid, ticket, now)
{
    ThermalTickPlayer(playerid, now);
    if (ThermalPlayer[playerid][ThermalPhase] == THERMAL_IDLE || ticket != ThermalPlayer[playerid][ThermalTicket]) return 1;
    ThermalPlayer[playerid][ThermalLastReply] = now;
    if (ThermalPlayer[playerid][ThermalPhase] == THERMAL_VIEWING) return 1;
    if (ThermalPlayer[playerid][ThermalHostLocked])
    {
        ThermalClose(playerid);
        return 1;
    }

    GetPlayerPos(playerid, ThermalPlayer[playerid][ThermalAnchorX], ThermalPlayer[playerid][ThermalAnchorY], ThermalPlayer[playerid][ThermalAnchorZ]);
    ThermalPlayer[playerid][ThermalBeforePose] = GetPlayerAnimationIndex(playerid);
    ThermalPlayer[playerid][ThermalPhase] = THERMAL_VIEWING;
    ThermalPlayer[playerid][ThermalPoseAt] = now;
    ThermalPlayer[playerid][ThermalRetryPose] = true;
    SetPlayerVelocity(playerid, 0.0, 0.0, 0.0);
    ThermalRaiseCamera(playerid);
    new text[THERMAL_SIGNAL_SIZE];
    ThermalFormatSignal(text, sizeof(text), "view", ticket, ThermalPlayer[playerid][ThermalLegacySignal]);
    PlayerTextDrawSetString(playerid, ThermalPlayer[playerid][ThermalSignal], text);
    return 1;
}

stock ThermalReadTicket(const params[], start)
{
    new len = strlen(params) - start;
    if (len < 1 || len > 9 || params[start] == '0') return 0;
    new value;
    for (new i = start; params[i]; i++)
    {
        if (params[i] < '0' || params[i] > '9') return 0;
        value = value * 10 + params[i] - '0';
    }
    return value;
}

stock ThermalCommand(playerid, const params[])
{
    if (isnull(params))
    {
        new E_THERMAL_PHASE:phase = ThermalPlayer[playerid][ThermalPhase];
        if (phase == THERMAL_IDLE) return ThermalRequestView(playerid, GetTickCount());
        ThermalClose(playerid);
        if (phase == THERMAL_PAIRING) return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Has cancelado la apertura del visor.");
        return 1;
    }
    if (strfind(params, "visor ", true) == 0) return ThermalReply(playerid, ThermalReadTicket(params, 6), GetTickCount());
    if (strfind(params, "fin ", true) == 0)
    {
        if (ThermalReadTicket(params, 4) == ThermalPlayer[playerid][ThermalTicket]) ThermalClose(playerid);
        return 1;
    }
    #if THERMAL_STANDALONE_EQUIPMENT
        if (!strcmp(params, "anim", true))
        {
            if (!ThermalIsOnFoot(playerid) || ThermalPlayer[playerid][ThermalHostLocked] || !ThermalHasCamera(playerid))
                return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Debes estar a pie y tener la cámara en la mano para probar la postura.");
            ThermalClose(playerid);
            return ThermalRaiseCamera(playerid, 8000);
        }
        if (!strcmp(params, "equipar", true)) return ThermalEquipCamera(playerid);
        if (!strcmp(params, "guardar", true))
        {
            if (ThermalRemoveIssued(playerid)) return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Has guardado la cámara térmica.");
            return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "No llevas una cámara recogida con /termica equipar.");
        }
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Usa /termica, /termica equipar o /termica guardar.");
    #else
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Usa /termica con la cámara térmica en la mano.");
    #endif
}

CMD:termica(playerid, const params[])
{
    return ThermalCommand(playerid, params);
}
