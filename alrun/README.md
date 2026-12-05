# AlRun

![Icono](icono.png)

App Android para registrar carreras y entrenamientos con GPS, de uso personal.
Parte de [RunnerUp](https://github.com/jonasoreland/runnerup)
(licencia GPL-3.0, © Jonas Oreland y colaboradores), commit de partida
`4053fba` (25-nov-2026).

**Estado:** compila; APK de depuración en `apk/`. Las pantallas se han
comprobado solo con capturas generadas en el ordenador (Robolectric), **no en un
teléfono ni en un emulador**: falta probarla en uso real.

Se instala como app nueva (`com.aker1305.alrun.debug`), no encima de
RunnerUp. Para pasar los datos: en RunnerUp, Ajustes → Mantenimiento →
Exportar base de datos; en AlRun, Importar.

## Cambios hechos

1. **Todo en español**
   - Traducidas las 73 cadenas que faltaban en el español original.
   - Pasados a ficheros de traducción los textos fijos en inglés del código:
     sincronización, pulsómetro, sensor de pasos, importar/exportar la base de
     datos, zonas de frecuencia cardíaca y menú de indicaciones de audio.
   - Añadido el español al módulo del reloj (Wear OS).
2. **Traducción revisada**
   - *Workout* = **entrenamiento**; *activity* = **actividad** (lo registrado).
   - **Frecuencia cardíaca** y **pulsómetro** (antes «ritmo cardiaco», «HRM»).
   - **Indicaciones de audio** (antes también «pistas» o «notificaciones»).
   - **Vuelta** (antes también «tramo») y **paso** (antes también «etapa»).
   - **Subir** (antes «Cargar»), **Reanudar** (antes «Reiniciar»).
   - Erratas y plurales de la voz corregidos («1 hora», «1 pulsación por minuto»).

3. **Requisitos del GPS, uno a uno**
   - Al pulsar «Iniciar GPS», un asistente pide lo que falte en orden: primero
     los **necesarios** y después los **opcionales**. Cada aviso dice cuál es,
     por ejemplo «Necesario (1 de 2): Ubicación precisa».
   - Necesarios: ubicación precisa («Mientras se usa la aplicación») y la
     ubicación del teléfono activada.
   - Opcionales (con «Omitir» o «No mostrar más»): notificaciones, actividad
     física (cadencia), dispositivos cercanos (solo con pulsómetro configurado)
     y optimización de batería.
   - Ya no se pide «Todo el tiempo» (no se usa reloj Wear OS).
   - Si Android ya no muestra la petición, explica qué tocar en los ajustes.
   - Al abrir la app no sale ningún aviso.
   - Deportes sin GPS (cinta, gimnasio): no piden ubicación.

4. **AlRun, con la estética de AlHiit**
   - Nombre **AlRun**. Icono: rayo rojo a brochazos sobre negro, con el mismo
     pincel que la «A» de AlHiit (icono adaptativo y monocromo, e icono de
     notificación).
   - Tema Material 3 oscuro con la misma paleta (generada desde `#D60012`),
     fondo negro y barras superiores negras.
   - Letra **Permanent Marker** en todos los textos (licencia en
     `codigo/tool/fonts/`).
   - Iconos de la app repintados a pincel: pestañas, deportes, pasos del
     entrenamiento, botones de la carrera y barras del GPS.
   - Scripts de los iconos en `codigo/tool/icon/`.

Siguen en inglés a propósito: mensajes internos de diagnóstico que no se ven,
la traza técnica del panel de depuración del pulsómetro y nombres propios
(Strava, Polar WearLink, Bluetooth LE…).

## Contenido

| Carpeta | Qué es |
|---|---|
| `codigo/` | Código fuente completo (Java, Android) con los cambios aplicados. |
| `apk/` | APK de depuración y su SHA-256. |
| `capturas/` | Pantallas generadas con Robolectric. |
| `historial/` | Los cambios desde RunnerUp (commit `4053fba`), como parches de git. |

## Compilar

Requiere Android Studio o el SDK de Android. Desde `codigo/`:

```bash
./gradlew assembleLatestDebug
```

Capturas (salen en `app/build/screens/`):

```bash
./gradlew :app:testLatestDebugUnitTest --tests '*ScreenshotTest*'
```

Por defecto usa mapas de OpenStreetMap (osmdroid); Mapbox solo se activa si se
configura. Las tareas disponibles se listan con `./gradlew tasks`.

Para reaplicar los cambios sobre una copia nueva del original:

```bash
git clone https://github.com/jonasoreland/runnerup.git
cd runnerup
git checkout 4053fba
git am ../historial/*.patch
```
