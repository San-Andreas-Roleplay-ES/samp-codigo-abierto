# Integración de la cámara térmica de mano

El módulo registra el objeto y el comando `/termica` con un único include en `SARP.pwn`. El acceso depende del modelo de la cámara en una de las manos del personaje. El servidor registra la posición y sincroniza la postura. El complemento inmoviliza al portador, aplica el efecto infrarrojo de GTA y controla el encuadre con el ratón en ese cliente. [Guía de uso](GUIA.md) · [Instalación para jugadores](INSTALACION.md)

## Cliente del portador

El archivo que se distribuye es `moonloader/thermal_camera.lua`. Solo lo necesita el portador. Los observadores reciben el modelo a través de SA-MP. [Script del visor](client/thermal_camera.lua) · [Guía de instalación y diagnóstico](INSTALACION.md)

El servidor inicia cada sesión con la señal privada `THERMAL_CAMERA/1/`. Si pasan dos segundos sin respuesta, vuelve a usar el mismo texto privado con el identificador histórico `LSFD/TIC/1/` para los visores de pruebas 1.1. El visor 1.2 reconoce ambos formatos. Las dos versiones comparten el plazo total de cinco segundos para abrir y permiten actualizar el servidor y el visor por separado.

## Servidor e inventario

- Distribuye la carpeta `models/thermal_camera` junto al resto de modelos del servidor y activa `useartwork 1` en `server.cfg`. Compila el gamemode con Pawn 3.10.10. [Modelo y textura](../../../models/thermal_camera)
- La base pública permite probar con `/termica equipar` y `/termica guardar`. Para que el inventario del servidor gestione la entrega del objeto, define `THERMAL_STANDALONE_EQUIPMENT` en `0` antes del include. Cualquier personaje con el modelo equipado en una mano puede usar `/termica`, sea cual sea su facción o skin.
- En ese inventario, adjunta `THERMAL_MODEL_ID` (por defecto `-21110`) con `SetPlayerAttachedObject` en la mano derecha (`6`) o izquierda (`5`). El módulo observa las altas, sustituciones y retiradas del mismo gamemode. El inventario mantiene el control del accesorio incluso si reutiliza la ranura de una cámara de pruebas. La configuración define la posición y rotación del modelo que entrega `/termica equipar`. [Configuración](config.inc)
- El servidor abre la sesión al recibir la confirmación del complemento. Si se retira la cámara, el jugador muere, cambia de interior o mundo, o el complemento deja de responder, el servidor cierra el visor. El tiempo de espera de una sesión activa es de 6,5 segundos.

## Pruebas

En Windows, ejecuta las pruebas desde la raíz del repositorio.

```powershell
.\scripts\test-thermal-camera.ps1 -Compiler .\pawno\pawncc.exe -Server .\.local-server\samp-server.exe -Lua lua
```

El script compila el gamemode con y sin los comandos de prueba y ejecuta las pruebas del servidor en una instancia local temporal con dos NPC. Requiere `FCNPC-DL.dll` junto a los plugins de esa instancia. Para comprobar solo el cliente, ejecuta `lua tests/thermal_camera_client.lua` con Lua 5.1 o LuaJIT.

Para la prueba visual, usa dos personajes con skins distintas, uno de ellos sin facción. Prueba el objeto en ambas manos. Comprueba desde el otro cliente la postura, la orientación de la pantalla y que el mundo conserva sus colores cuando el portador abre y cierra el visor. La configuración de producción del anticheat está pendiente de validación con el equipo del servidor.
