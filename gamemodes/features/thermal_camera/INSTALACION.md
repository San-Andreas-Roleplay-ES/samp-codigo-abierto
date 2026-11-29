# Instalar el visor de la cámara térmica

Esta guía es para quien quiera mirar por la cámara en **GTA San Andreas 1.0 US para Windows con SA-MP 0.3.DL-R1**. Cualquier personaje que lleve el objeto en una mano puede usarlo. Si solo quieres ver a otra persona con la cámara, basta con entrar al servidor. SA-MP descarga el modelo automáticamente.

El complemento es `thermal_camera.lua`. **MoonLoader** lo ejecuta dentro de GTA y **moonsamp** le permite recibir la señal de `/termica`. El visor activa el efecto infrarrojo y te deja mirar con el ratón.

**Por ahora, úsalo en el servidor de pruebas.** Falta validar el visor y sus dependencias con el anticheat de producción de SARP.

## Instalar por primera vez

1. **Cierra GTA y localiza la carpeta del juego.** Abre la carpeta que contiene `gta_sa.exe`. Si usas un acceso directo, haz clic derecho y elige **Abrir ubicación del archivo**. Si vas a sustituir archivos de una instalación con mods, guarda antes una copia de los originales.
2. **Prepara el cargador de mods.** Si ya te funciona CLEO o Mod Loader, pasa al paso 3. En una instalación limpia, descarga **Silent’s ASI Loader** y extrae su contenido junto a `gta_sa.exe`. Ahí deben quedar `vorbisFile.dll` y `vorbisHooked.dll`. [Descargar desde la página de Silent](https://silentsblog.com/mods/gta-sa/#asiloader)
3. **Instala MoonLoader 0.26.5.** Extrae el contenido completo del ZIP en la carpeta del juego. Verás `MoonLoader.asi` junto a `gta_sa.exe` y una carpeta llamada `moonloader`. Si ya tienes esta versión funcionando, continúa con el paso 4. [Descargar MoonLoader](https://www.blast.hk/moonloader/files/moonloader-026.zip)
4. **Instala moonsamp 0.11.7.** Extrae `moonsamp.zip` en la carpeta del juego. Combina las carpetas `moonloader` si Windows lo pide. Debe quedar `moonsamp.asi` junto a `gta_sa.exe`. [Descargar moonsamp](https://github.com/akacross/moonsamp/releases/download/v0.11.7/moonsamp.zip)
5. **Copia el visor.** En GitHub, abre el archivo enlazado y pulsa el botón de descarga **Download raw file**. Guárdalo como `thermal_camera.lua` dentro de `moonloader`. Si el servidor te pasó el visor en ZIP, extráelo junto a `gta_sa.exe`. En ambos casos la ruta final es **`moonloader/thermal_camera.lua`**. [Descargar el archivo del visor](client/thermal_camera.lua)

## Si ya probaste la versión anterior

Cierra GTA y mueve `moonloader/lsfd_thermal_camera.lua` fuera de la carpeta `moonloader` antes de copiar el nuevo archivo del paso 5. Así se carga una sola copia del visor. Puedes conservar los mods que instalaste en los pasos 2 a 4.

## Comprobar que funciona

Entra al servidor de pruebas, ponte a pie y escribe `/termica equipar`. Si el servidor entrega la cámara desde el inventario, equípala desde allí. Con el objeto en cualquiera de las dos manos, usa **`/termica`**. Verás el rumbo y la escala de calor. Mueve el ratón para mirar y vuelve a escribir `/termica` para bajar la cámara. [Guía de uso](GUIA.md)

| Qué ves | Qué hacer |
| --- | --- |
| «Necesitas tener la cámara térmica en la mano» | Equipa la cámara en la mano derecha o izquierda. Llevarla en la espalda o guardada en el inventario no habilita el visor. |
| «El visor no respondió» tras cinco segundos | Cierra GTA y revisa la ruta del paso 5. En `moonloader/moonloader.log`, busca `Thermal Camera: Loaded successfully`. En `moonsamp.log`, junto a `gta_sa.exe`, comprueba que aparezca `ready`. |
| Ya tengo `SAMPFUNCS.asi` y moonsamp figura como inactivo | moonsamp se desactiva al encontrar SAMPFUNCS. Para probar esta instalación, usa una copia de GTA y renombra allí `SAMPFUNCS.asi` a `SAMPFUNCS.asi.off` con el juego cerrado. [Instrucciones de moonsamp](https://github.com/akacross/moonsamp/blob/v0.11.7/README.md#install) |
| CLEO muestra «couldn't register opcode handler» al arrancar | El equipo de pruebas reprodujo este aviso con CLEO+ 1.2.0 y moonsamp 0.11.7. Conserva `cleo.log` para que pueda revisar tu caso. |
