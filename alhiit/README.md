# AlHiit

<img src="icono.png" width="160" alt="Icono de AlHiit: A roja a brochazos sobre negro">

Temporizador de intervalos para Android, de uso personal, en español de España.
Parte del código de [OpenHIIT](https://github.com/a-mabe/OpenHIIT)
(licencia MIT, © Abby Mabe), pero es una app propia: identificador
`com.aker1305.alhiit`, versión 1.0.0.

## Funciones

- **Voz** (Ajustes → Anuncios por voz): «Serie 2 de 4. Tanda 3 de 8.»
  - Funciona con la pantalla bloqueada y en segundo plano.
  - Baja el volumen de Spotify u otras apps mientras habla.
- **Serie asimétrica** (opcional por temporizador): divide cada tanda en partes
  de distinta duración, p. ej. 30/20/10 s, con nombre y pausa opcionales.
- **Estructura libre**: tandas seguidas o con descanso, descanso tras cada serie
  (también la última) y repeticiones.
- **Música al empezar** (Ajustes → Audio → Música al empezar el entreno):
  al iniciar un entreno pulsa «Play» en la app elegida (Spotify, reproductor de
  archivos locales…) o en el último reproductor usado.
- Icono propio: A roja a brochazos sobre negro (también en la notificación).

Terminología: **serie** = una vuelta completa; **tanda** = cada intervalo de
trabajo de la serie; **parte** = cada tramo de una tanda asimétrica.

## Contenido

| Carpeta | Qué es |
|---|---|
| `apk/` | `AlHiit-1.0.0.apk` listo para instalar y su SHA-256. |
| `codigo/` | Código fuente completo (Flutter, solo Android). |
| `historial/` | Los 11 cambios desde OpenHIIT (commit `f95cf50`), como parches de git. |
| `icono.png` | Icono a 1024 × 1024 px. |

## Instalar

1. Descargar `apk/AlHiit-1.0.0.apk` en el móvil y abrirlo.
2. Permitir «Instalar apps desconocidas» si Android lo pide.
3. Requisitos: Android 7.0 o superior y la voz en español instalada en
   Ajustes → Sistema → Idioma → Salida de texto a voz.

**Es una app nueva**: no se instala encima de la versión anterior («AlHiit»
basada en OpenHIIT, identificador `com.aker1305.openhiit_es`, hasta la b62). Las dos
pueden convivir. Para pasar los temporizadores: Exportar en la anterior →
Importar en la nueva. Después se puede desinstalar la anterior.

## Configurar un entreno

Editor del temporizador → General:

| Campo | Qué hace |
|---|---|
| Tandas por serie | Nº de intervalos de trabajo en cada serie. |
| Trabajo | Duración de cada tanda (con serie asimétrica, el total de sus partes). |
| Serie asimétrica | Partes de la tanda; si suman menos que «Trabajo», el resto se añade como última parte; si suman más, no deja guardar. La pausa entre partes es tiempo extra. |
| Descanso entre tandas | Opcional. 0 = las tandas van seguidas. |
| Repeticiones de la serie | 0 = una serie; 3 = 4 series en total. |
| Descanso tras cada serie | Opcional. Después de cada serie, también de la última. |

Ejemplo: 3 tandas asimétricas seguidas, 30 s de descanso y todo 3 veces →
Tandas 3, Descanso entre tandas 0, Repeticiones 2, Descanso tras cada serie 30 s.

## Música al empezar

Opciones: «No iniciar música» (por defecto), «Último reproductor usado» o una de
las apps de música instaladas (la lista muestra las que aceptan botones
multimedia o se declaran como apps de música).

Cómo funciona: al empezar el entreno AlHiit envía «Play» a la app elegida, como
haría el botón de unos auriculares, sin abrirla. Si 1,5 s después no suena nada,
envía «Play» al sistema, que reanuda el último reproductor usado.

Limitaciones: depende de que la app de música acepte esa orden; no elige
playlist (continúa lo último que reprodujera esa app). Pendiente de probar en
el móvil con Spotify y con el reproductor de archivos locales.

## Firma (importante)

El APK está firmado con una clave propia que **no está en este repositorio**
(`openhiit-es.jks`, alias `openhiit-es`; se reutiliza la misma clave). Se guarda
aparte, en privado. Sin esa clave, una versión nueva no se puede instalar encima
de la actual.

## Compilar

Compilado con Flutter 3.47.9 estable.

```bash
cd codigo
# android/key.properties (no se sube al repositorio):
#   storePassword=...
#   keyPassword=...
#   keyAlias=openhiit-es
#   storeFile=/ruta/a/openhiit-es.jks
flutter pub get
flutter test
flutter build apk --release --build-number=2 --android-skip-build-dependency-validation
```

- Subir `--build-number` (y la versión en `pubspec.yaml` si se quiere) en cada
  versión nueva para que se instale como actualización.
- `--android-skip-build-dependency-validation`: con Flutter 3.47 hace falta porque el
  proyecto usa Android Gradle Plugin 8.9.1 y esa versión de Flutter pide 8.11.1.
- Al compilar, Flutter puede añadir líneas automáticas a `android/gradle.properties`.
- El icono se genera con `tool/icon/brush_a.py` y `dart run flutter_launcher_icons`.

## Código

- `packages/background_hiit_timer/`: copia local de la librería del temporizador
  (MIT, © Abigail Mabe) con la voz en el servicio de segundo plano.
- `lib/core/utils/interval_calculation.dart` (`generateIntervalPlan`): genera los
  intervalos con su ficha (tipo, serie, tanda, parte).
- `lib/core/services/music_player_service.dart` y
  `android/app/src/main/kotlin/com/aker1305/alhiit/MusicPlayers.kt`: música.
- Tests: `codigo/test/` (25 tests: intervalos, voz, serie asimétrica, migración de
  base de datos, formulario y música).

## Licencia

MIT. Se conserva el aviso de OpenHIIT (© 2023 Abby Mabe) junto al de AlHiit
(`codigo/LICENSE`), como exige esa licencia. En la app figura en
Ajustes → Acerca de → «Basada en OpenHIIT».

## Estado

- Verificado con tests automáticos y análisis estático. Los tests de integración
  (necesitan dispositivo) no se han ejecutado.
- 1.0.0 pendiente de probar en el móvil, sobre todo la música.
