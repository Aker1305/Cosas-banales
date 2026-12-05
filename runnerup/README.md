# RunnerUp (versión personal)

App Android para registrar carreras y entrenamientos con GPS, de uso personal.
Parte de [RunnerUp](https://github.com/jonasoreland/runnerup)
(licencia GPL-3.0, © Jonas Oreland y colaboradores), commit de partida
`4053fba` (25-nov-2026).

**Estado:** código modificado, **sin compilar ni probar todavía**: no hay APK.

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

Siguen en inglés a propósito: mensajes internos de diagnóstico que no se ven,
la traza técnica del panel de depuración del pulsómetro y nombres propios
(Strava, Polar WearLink, Bluetooth LE…).

## Contenido

| Carpeta | Qué es |
|---|---|
| `codigo/` | Código fuente completo (Java, Android) con los cambios aplicados. |
| `historial/` | Los cambios desde RunnerUp (commit `4053fba`), como parches de git. |

## Compilar

Requiere Android Studio o el SDK de Android. Desde `codigo/`:

```bash
./gradlew assembleLatestDebug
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
