#include <YSI_Coding\y_hooks>

// Pendiente en el GM oficial: rango de staff, ID de cuenta y conexion MySQL.
stock bool:HA_Permiso(playerid) { return IsPlayerAdmin(playerid) != 0; }
stock HA_Cuenta(targetid) {
    #pragma unused targetid
    return 0;
}
stock MySQL:HA_DB() { return MYSQL_INVALID_HANDLE; }

static haUid[MAX_PLAYERS];
static haSerial[MAX_PLAYERS], haPage[MAX_PLAYERS],
    haCount[MAX_PLAYERS], bool:haNext[MAX_PLAYERS], haName[MAX_PLAYERS][MAX_PLAYER_NAME+1],
    haCat[MAX_PLAYERS], haTotals[MAX_PLAYERS][5], bool:haEmpty[MAX_PLAYERS];
static const haLabels[][] = {"Expulsiones (Bans)", "Carceles administrativas", "Kicks", "Tickets", "Historial completo"};
static const haTypes[][] = {"BAN", "AJAIL", "KICK", "TICKET"};
static const haColors[][] = {"{FF7777}", "{FFB454}", "{FFDE79}", "{83CFFF}", "{FFFFFF}"};

hook OnPlayerDisconnect(playerid, reason)
{
    // Ignorar consultas pendientes si se reutiliza el ID.
    haSerial[playerid]++;
    return 1;
}

stock HA_Menu(playerid)
{
    new title[65], body[512]="Categoria\tRegistros\n", row[90];
    format(title, sizeof title, "{FFB454}Historial administrativo | {FFFFFF}%s", haName[playerid]);
    for(new i; i < 5; i++) {
        format(row, sizeof row, "%s%s\t{FFFFFF}%d\n", haColors[i], haLabels[i], haTotals[playerid][i]);
        strcat(body, row);
    }
    Dialog_Show(playerid, HAMenu, DIALOG_STYLE_TABLIST_HEADERS, title, body, "Abrir", "Cerrar");
    return 1;
}

static const haTitles[][] = {"Expulsion", "Carcel administrativa", "Kick", "Ticket"};
static haRowType[MAX_PLAYERS][10];

stock HA_Row(playerid, body[], size, cat, const date[], const admin[], const status[], const reason[], const extra[])
{
    static detail[960];
    new key[16], line[155], tint[9], text[260];
    if(!strcmp(status, "Activo", true)) tint = "{FF8075}";
    else if(!strcmp(status, "Vencido", true)) tint = "{FFC370}";
    else tint = "{86D9BA}";

    new column, pos;
    for(new i; reason[i] && i < 240; i++)
    {
        if(column >= 54 || (column >= 42 && reason[i] == ' '))
        {
            text[pos++] = '\n';
            column = 0;
            if(reason[i] == ' ') continue;
        }
        text[pos++] = reason[i];
        column++;
    }
    text[pos] = EOS;
    if(!text[0]) format(text, sizeof text, "Sin especificar");

    format(detail, sizeof detail, "{A9B7C9}Estado:  %s%s\n{A9B7C9}Fecha:  {FFFFFF}%s\n{A9B7C9}Administrador:  {FFFFFF}%s",
        tint, status, date, admin);
    if(extra[0])
    {
        strcat(detail, "\n{CED8E5}");
        strcat(detail, extra);
    }
    strcat(detail, cat == 3 ? ("\n\n{FFB454}Asunto\n{FFFFFF}") : ("\n\n{FFB454}Motivo\n{FFFFFF}"));
    strcat(detail, text);

    haRowType[playerid][haCount[playerid]] = cat;
    format(key, sizeof key, "ha.item.%d", haCount[playerid]++);
    SetPVarString(playerid, key, detail);
    format(line, sizeof line, "%s\t%s%s\t{FFFFFF}%s\t%s%s\n",
        date, haColors[cat], haTypes[cat], admin, tint, status);
    strcat(body, line, size);
}

stock HA_List(playerid, body[], size)
{
    new title[65], c = haCat[playerid];
    format(title, sizeof title, "%s | %s | %d/%d", haName[playerid], haLabels[c], haPage[playerid]+1, (haTotals[playerid][c]+9)/10);
    if(!haCount[playerid]) {
        Dialog_Show(playerid, HAEmpty, DIALOG_STYLE_MSGBOX, haLabels[c], "No hay registros en esta categoria.", "Volver", "Cerrar");
        return 1;
    }
    if(haPage[playerid]) strcat(body, "{FFB454}<< Anterior\n", size);
    if(haNext[playerid]) strcat(body, "{FFB454}Siguiente >>\n", size);
    Dialog_Show(playerid, HALista, DIALOG_STYLE_TABLIST_HEADERS, title, body, "Seleccionar", "Volver");
    return 1;
}

static const haSample[] = {0, 1, 2, 3, 1, 1, 2, 1, 0, 1, 1, 2, 1, 3, 1, 2, 1, 0, 1, 2, 1, 1};
stock HA_SamplePage(playerid)
{
    static body[1600];
    format(body, sizeof body, "Fecha\tTipo\tAdministrador\tEstado\n");
    new skip = haPage[playerid] * 10;
    for(new i; i < sizeof haSample; i++)
    {
        new c = haSample[i];
        if(haCat[playerid] != 4 && c != haCat[playerid]) continue;
        if(skip > 0) { skip--; continue; }
        if(haCount[playerid] == 10) { haNext[playerid] = true; break; }

        new date[24], admin[24], status[20], reason[96], extra[220];
        format(date, sizeof date, "%02d/10/2026 14:30:00", 22-i);
        format(admin, sizeof admin, "Staff_%02d", i%4+1);
        switch(c)
        {
            case 0:
            {
                format(admin, sizeof admin, "ANTICHEAT");
                format(reason, sizeof reason, "Alerta automatica de prueba");
                if(!i)
                {
                    format(status, sizeof status, "Activo");
                    format(extra, sizeof extra, "Alcance: Cuenta\nDuracion: Permanente");
                }
                else if(i == 8)
                {
                    format(status, sizeof status, "Vencido");
                    format(extra, sizeof extra, "Alcance: Cuenta\nVencimiento: %02d/10/2026 15:30:00", 22-i);
                }
                else
                {
                    format(status, sizeof status, "Inactivo");
                    format(extra, sizeof extra, "Desbaneado por: Staff_Demo\nDesbaneo: %02d/10/2026 15:10:00", 22-i);
                }
            }
            case 1:
            {
                format(status, sizeof status, "Cumplido");
                format(reason, sizeof reason, "DM en zona segura");
                format(extra, sizeof extra, "Duracion: %d minutos", 30*(1+i%3));
            }
            case 2:
            {
                format(status, sizeof status, "Ejecutado");
                format(reason, sizeof reason, "AFK en via publica");
                extra[0] = 0;
            }
            case 3:
            {
                format(status, sizeof status, "Cerrado");
                format(reason, sizeof reason, "Consulta de normativa");
                format(extra, sizeof extra, "Resolucion: Consulta respondida");
            }
        }
        HA_Row(playerid, body, sizeof body, c, date, admin, status, reason, extra);
    }
    return HA_List(playerid, body, sizeof body);
}

// v_ha es una vista propuesta. La fila 11 indica si hay otra pagina.
// En extra se separan con | los campos opcionales (duracion, desbaneo, etc.).
stock HA_Query(playerid, bool:summary)
{
    new q[480], filter[40];
    if(summary)
        format(q, sizeof q, "SELECT tipo,COUNT(*) AS total FROM v_ha WHERE cuenta_id=%d AND tipo IN ('BAN','AJAIL','KICK','TICKET') GROUP BY tipo", haUid[playerid]);
    else {
        if(haCat[playerid] < 4) format(filter, sizeof filter, " AND tipo='%s'", haTypes[haCat[playerid]]);
        format(q, sizeof q, "SELECT fecha AS momento,tipo,admin,estado,motivo,extra FROM v_ha WHERE cuenta_id=%d AND tipo IN ('BAN','AJAIL','KICK','TICKET')%s ORDER BY fecha DESC,tipo DESC,registro_id DESC LIMIT %d,11", haUid[playerid], filter, haPage[playerid]*10);
    }
    if(!mysql_tquery(HA_DB(), q, "HA_Resultado", "iii", playerid, haSerial[playerid], _:summary))
        return SendClientMessage(playerid, COLOR_FADE3, "[HA] No se pudo enviar la consulta.");
    SetTimerEx("HA_Timeout", 10000, false, "ii", playerid, haSerial[playerid]);
    return 1;
}

forward HA_Timeout(playerid, serial);
public HA_Timeout(playerid, serial)
{
    if(IsPlayerConnected(playerid) && serial == haSerial[playerid] && HA_Permiso(playerid))
    {
        haSerial[playerid]++;
        SendClientMessage(playerid, COLOR_FADE3, "[HA] La consulta tardo demasiado. Intentalo de nuevo.");
    }
    return 1;
}

stock HA_Clean(s[])
{
    for(new i; s[i]; i++) if(s[i] < 32 || s[i]=='{' || s[i]=='}') s[i]=' ';
}
forward HA_Resultado(playerid, serial, summary);
public HA_Resultado(playerid, serial, summary)
{
    if(!IsPlayerConnected(playerid) || serial != haSerial[playerid] || !HA_Permiso(playerid)) return 1;
    haSerial[playerid]++;
    if(Dialog_Opened(playerid)) return 1;
    static body[1600];
    format(body, sizeof body, "Fecha\tTipo\tAdministrador\tEstado\n");
    new rows = cache_num_rows();
    for(new i; i < rows; i++) {
        new tipo[16], c;
        cache_get_value_name(i, "tipo", tipo);
        while(c < 4 && strcmp(tipo, haTypes[c], true)) c++;
        if(c == 4 || !tipo[0]) continue;
        if(summary) {
            new total;
            cache_get_value_name_int(i, "total", total);
            haTotals[playerid][c] += total;
            haTotals[playerid][4] += total;
            continue;
        }
        if(haCount[playerid] == 10) { haNext[playerid] = true; break; }
        new fecha[20], stamp[20], admin[32], estado[24], motivo[241], extra[320];
        cache_get_value_name(i, "momento", stamp);
        cache_get_value_name(i, "admin", admin);
        cache_get_value_name(i, "estado", estado);
        cache_get_value_name(i, "motivo", motivo);
        cache_get_value_name(i, "extra", extra);
        HA_Clean(stamp);
        HA_Clean(admin);
        HA_Clean(estado);
        HA_Clean(motivo);
        HA_Clean(extra);
        if(strlen(stamp) == 19)
            format(fecha, sizeof fecha, "%c%c/%c%c/%c%c%c%c %s", stamp[8], stamp[9], stamp[5], stamp[6],
                stamp[0], stamp[1], stamp[2], stamp[3], stamp[11]);
        else format(fecha, sizeof fecha, "Sin fecha");
        for(new j; extra[j]; j++) if(extra[j] == '|') extra[j] = '\n';
        HA_Row(playerid, body, sizeof body, c, fecha, admin, estado, motivo, extra);
    }
    if(summary) return HA_Menu(playerid);
    return HA_List(playerid, body, sizeof body);
}

stock HA_Load(playerid, bool:summary)
{
    haSerial[playerid]++;
    new key[16];
    for(new i; i < haCount[playerid]; i++)
    {
        format(key, sizeof key, "ha.item.%d", i);
        DeletePVar(playerid, key);
    }
    haCount[playerid] = 0;
    haNext[playerid] = false;
    if(summary) {
        haPage[playerid] = 0;
        for(new i; i < 5; i++) haTotals[playerid][i] = 0;
    }
    if(haUid[playerid]) return HA_Query(playerid, summary);
    if(!summary) return HA_SamplePage(playerid);
    if(!haEmpty[playerid]) {
        for(new i; i < sizeof haSample; i++) haTotals[playerid][haSample[i]]++;
        haTotals[playerid][4] = sizeof haSample;
    }
    return HA_Menu(playerid);
}

stock HA_Demo(playerid, bool:emptyMode)
{
    haUid[playerid] = 0;
    haEmpty[playerid] = emptyMode;
    format(haName[playerid], sizeof haName[], emptyMode ? ("DEMO - Sin_Datos") : ("DEMO - Alex_Rios"));
    return HA_Load(playerid, true);
}

CMD:historialadmin(playerid, params[])
{
    new targetid;
    if(!HA_Permiso(playerid)) return SendClientMessage(playerid, COLOR_FADE3, "[HA] Acceso restringido.");
    haSerial[playerid]++;
    if(params[0] && !strcmp(params, "demo", true)) return HA_Demo(playerid, false);
    if(params[0] && !strcmp(params, "vacio", true)) return HA_Demo(playerid, true);
    if(!params[0] || params[0] == 1) targetid = playerid;
    else if(sscanf(params, "u", targetid) || targetid < 0 || targetid >= MAX_PLAYERS || !IsPlayerConnected(targetid))
        return SendClientMessage(playerid, COLOR_GRAD1, "USO: /ha [ID o nombre conectado] | /ha demo | /ha vacio");
    new uid = HA_Cuenta(targetid);
    if(uid <= 0 || HA_DB()==MYSQL_INVALID_HANDLE)
        return SendClientMessage(playerid, COLOR_FADE3, "[HA] Historial no disponible. Usa /ha demo para probar el menu.");
    haUid[playerid] = uid;
    GetPlayerName(targetid, haName[playerid], sizeof haName[]);
    return HA_Load(playerid, true);
}
alias:historialadmin("ha")

Dialog:HAMenu(playerid, response, listitem, inputtext[])
{
    if(!response || !HA_Permiso(playerid) || listitem < 0 || listitem > 4) return 1;
    haCat[playerid] = listitem;
    haPage[playerid] = 0;
    if(!haTotals[playerid][listitem]) {
        Dialog_Show(playerid, HAEmpty, DIALOG_STYLE_MSGBOX, haLabels[listitem], "No hay registros en esta categoria.", "Volver", "Cerrar");
        return 1;
    }
    return HA_Load(playerid, false);
}

Dialog:HAEmpty(playerid, response, listitem, inputtext[])
{
    if(response && HA_Permiso(playerid)) return HA_Load(playerid, true);
    return 1;
}

Dialog:HALista(playerid, response, listitem, inputtext[])
{
    if(!HA_Permiso(playerid)) return 1;
    if(!response) return HA_Load(playerid, true);
    if(listitem < 0) return 1;
    if(listitem < haCount[playerid]) {
        new key[16], detalle[960], title[65], cat = haRowType[playerid][listitem];
        format(title, sizeof title, "%s%s {FFFFFF}| %s", haColors[cat], haTitles[cat], haName[playerid]);
        format(key, sizeof key, "ha.item.%d", listitem);
        GetPVarString(playerid, key, detalle, sizeof detalle);
        Dialog_Show(playerid, HADetalle, DIALOG_STYLE_MSGBOX, title, detalle, "Volver", "Cerrar");
        return 1;
    }
    if(haPage[playerid] && listitem == haCount[playerid]) haPage[playerid]--;
    else if(haNext[playerid] && listitem == haCount[playerid]+(haPage[playerid] > 0 ? 1 : 0)) haPage[playerid]++;
    else return 1;
    return HA_Load(playerid, false);
}

Dialog:HADetalle(playerid, response, listitem, inputtext[])
{
    if(response && HA_Permiso(playerid)) return HA_Load(playerid, false);
    return 1;
}
