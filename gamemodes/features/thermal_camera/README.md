# Integración de la cámara térmica de LSFD

El módulo registra el objeto y el comando `/termica` con un único include en `SARP.pwn`. El servidor comprueba el objeto en mano, registra la posición y sincroniza la postura. El complemento inmoviliza al portador, aplica el efecto infrarrojo de GTA y controla el encuadre con el ratón en ese cliente. [Guía de uso](GUIA.md)

## Cliente del portador

1. En GTA San Andreas 1.0 US con SA-MP 0.3.DL-R1, instala [MoonLoader 0.26.5](https://www.blast.hk/threads/13305/).
2. Extrae `moonsamp.zip` en la carpeta de `gta_sa.exe`. Si esa instalación tiene `SAMPFUNCS.asi`, sigue las instrucciones del autor para desactivarlo y cargar moonsamp. [moonsamp 0.11.7](https://github.com/akacross/moonsamp/releases/tag/v0.11.7)
3. Copia el script en `GTA San Andreas/moonloader/lsfd_thermal_camera.lua` y abre el juego. [Script del visor](client/lsfd_thermal_camera.lua)

Al arrancar GTA, comprueba que `moonloader/moonloader.log` registre el script `lsfd_thermal_camera.lua`. La versión de SA-MP que detectó moonsamp queda en `moonsamp.log`, junto a `gta_sa.exe`.

Solo quien usa el visor necesita el complemento. Los observadores reciben el modelo mediante la descarga normal de SA-MP. Si el portador carece del complemento, el intento caduca a los cinco segundos y conserva el control de su personaje.

## Servidor e inventario

- Distribuye la carpeta `models/thermal_camera` junto al resto de modelos del servidor y activa `useartwork 1` en `server.cfg`. Compila el gamemode con Pawn 3.10.10. [Modelo y textura](../../../models/thermal_camera)
- La base pública permite probar con `/termica equipar` y `/termica guardar`. Para delegar la entrega y sus permisos al inventario de LSFD, define `THERMAL_STANDALONE_EQUIPMENT` en `0` antes del include. El jugador sigue usando `/termica` para abrir y cerrar el visor.
- En ese inventario, adjunta `THERMAL_MODEL_ID` (por defecto `-21110`) con `SetPlayerAttachedObject` en la mano derecha (`6`) o izquierda (`5`). El módulo observa las altas, sustituciones y retiradas del mismo gamemode. La posición y rotación de la cámara de pruebas se ajustan en la [configuración](config.inc).
- El servidor abre la sesión al recibir la confirmación del complemento. Si se retira la cámara, el jugador muere, cambia de interior o mundo, o el complemento deja de responder, el servidor cierra el visor. El tiempo de espera de una sesión activa es de 6,5 segundos.

## Pruebas

En Windows, ejecuta las pruebas desde la raíz del repositorio.

```powershell
.\scripts\test-thermal-camera.ps1 -Compiler .\pawno\pawncc.exe -Server .\.local-server\samp-server.exe -Lua lua
```

El script compila el gamemode con y sin los comandos de prueba y ejecuta las pruebas del servidor en una instancia local temporal con dos NPC. Requiere `FCNPC-DL.dll` junto a los plugins de esa instancia. Para comprobar solo el cliente, ejecuta `lua tests/thermal_camera_client.lua` con Lua 5.1 o LuaJIT.

Para la prueba visual, usa dos clientes cerca uno del otro. Con una skin de bombero, comprueba que el visor queda a la altura de la cara, la segunda mano apoya la cámara y el ratón permite barrer la escena sin caminar. Desde el otro cliente, comprueba la orientación y que el mundo conserva sus colores al abrir y cerrar el visor.
