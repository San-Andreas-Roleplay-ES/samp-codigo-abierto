stock bool:ThermalRegisterModel()
{
    AddSimpleModel(-1, THERMAL_BASE_MODEL, THERMAL_MODEL_ID, THERMAL_DFF, THERMAL_TXD);
    new dff[64], txd[64];
    ThermalModelReady = FindModelFileNameFromCRC(THERMAL_DFF_CRC, dff, sizeof(dff)) != 0
        && FindTextureFileNameFromCRC(THERMAL_TXD_CRC, txd, sizeof(txd)) != 0
        && !strcmp(dff, THERMAL_DFF) && !strcmp(txd, THERMAL_TXD);
    if (!ThermalModelReady) print("[TIC] Revisa los archivos de models/thermal_camera y useartwork.");
    return ThermalModelReady;
}

stock bool:ThermalIsOnFoot(playerid)
{
    if (!IsPlayerConnected(playerid) || IsPlayerNPC(playerid) || GetPlayerState(playerid) != PLAYER_STATE_ONFOOT)
        return false;
    new Float:health;
    GetPlayerHealth(playerid, health);
    return health > 0.0;
}

stock bool:ThermalHasCamera(playerid)
{
    for (new slot = 0; slot < MAX_PLAYER_ATTACHED_OBJECTS; slot++)
    {
        if ((ThermalPlayer[playerid][ThermalHeldSlots] & (1 << slot)) && IsPlayerAttachedObjectSlotUsed(playerid, slot))
            return true;
    }
    return false;
}

stock ThermalTrackAttachment(playerid, slot, modelid, bone)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || slot < 0 || slot >= MAX_PLAYER_ATTACHED_OBJECTS) return 0;
    if (ThermalPlayer[playerid][ThermalIssuedSlot] == slot)
        ThermalPlayer[playerid][ThermalIssuedSlot] = THERMAL_NO_SLOT;
    if (modelid == THERMAL_MODEL_ID && (bone == THERMAL_RIGHT_HAND || bone == THERMAL_LEFT_HAND))
    {
        if (!ThermalPlayer[playerid][ThermalHeldSlots]) ThermalPreloadPose(playerid);
        ThermalPlayer[playerid][ThermalHeldSlots] |= 1 << slot;
    }
    else
    {
        ThermalPlayer[playerid][ThermalHeldSlots] &= ~(1 << slot);
        if (ThermalPlayer[playerid][ThermalPhase] != THERMAL_IDLE && !ThermalHasCamera(playerid))
            ThermalClose(playerid);
    }
    return 1;
}

stock ThermalEquipCamera(playerid)
{
    if (!ThermalIsOnFoot(playerid))
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Debes estar a pie para recoger la cámara.");
    if (!ThermalModelReady || !ThermalPlayer[playerid][ThermalAssetsReady])
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "El modelo de la cámara todavía no está disponible.");
    if (ThermalHasCamera(playerid))
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Ya llevas la cámara térmica en la mano.");

    for (new slot = MAX_PLAYER_ATTACHED_OBJECTS - 1; slot >= 0; slot--)
    {
        if (IsPlayerAttachedObjectSlotUsed(playerid, slot)) continue;
        if (!SetPlayerAttachedObject(playerid, slot, THERMAL_MODEL_ID, THERMAL_RIGHT_HAND,
            ThermalHandOffset[0], ThermalHandOffset[1], ThermalHandOffset[2],
            ThermalHandRotation[0], ThermalHandRotation[1], ThermalHandRotation[2])) break;
        ThermalPlayer[playerid][ThermalIssuedSlot] = slot;
        return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "Cámara térmica en mano. Usa /termica para mirar la pantalla.");
    }
    return SendClientMessage(playerid, THERMAL_MESSAGE_COLOUR, "No se pudo colocar la cámara. Comprueba los accesorios disponibles.");
}

stock ThermalRemoveIssued(playerid)
{
    new slot = ThermalPlayer[playerid][ThermalIssuedSlot];
    if (slot == THERMAL_NO_SLOT) return 0;
    if (IsPlayerAttachedObjectSlotUsed(playerid, slot)) return RemovePlayerAttachedObject(playerid, slot);
    ThermalTrackAttachment(playerid, slot, 0, 0);
    return 0;
}
