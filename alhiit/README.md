# AlHiit

<img src="icono.png" width="160" alt="Icono de AlHiit: A roja a brochazos sobre negro">

Temporizador de intervalos para Android, de uso personal, en español de España.
Parte del código de [OpenHIIT](https://github.com/a-mabe/OpenHIIT)
(licencia MIT, © Abby Mabe), pero es una app propia: identificador
`com.aker1305.alhiit`, versión 1.2.0.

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
- **Imagen propia**:
  - Icono: A roja a brochazos sobre negro (también en la notificación).
  - Toda la app con letra de rotulador (Permanent Marker, licencia Apache 2.0),
    cronómetro incluido; los números tienen el mismo ancho para que no se muevan.
  - Iconos dentro de la app dibujados a pincel (fuente propia `AlHiitIcons`).
  - Tema negro y rojo por defecto; modo claro y color de énfasis en Ajustes.
- **Colores del entreno** (Ajustes → Entrenamiento): color de fondo de cada fase
  (preparación, calentamiento, trabajo, pausa entre partes, descanso entre tandas,
  descanso de serie, enfriamiento), con «Restaurar» para volver a la paleta AlHiit.

<img src="capturas/entreno.png" width="220" alt="Pantalla de entreno">
<img src="capturas/colores.png" width="220" alt="Colores del entreno">

Terminología: **serie** = una vuelta completa; **tanda** = cada intervalo de
trabajo de la serie; **parte** = cada tramo de una tanda asimétrica.

## Contenido

| Carpeta | Qué es |
|---|---|
| `apk/` | `AlHiit-1.2.0-arm64.apk` (23 MB, móviles de 64 bits) y `AlHiit-1.2.0.apk` (63 MB, universal), con su SHA-256. |
| `capturas/` | Capturas de pantalla e iconos. |
| `codigo/` | Código fuente completo (Flutter, solo Android). |
| `historial/` | Los 13 cambios desde OpenHIIT (commit `f95cf50`), como parches de git. |
| `icono.png` | Icono a 1024 × 1024 px. |

## Instalar

1. Descargar `apk/AlHiit-1.2.0.apk` en el móvil y abrirlo.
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

Cómo funciona:
- App elegida: AlHiit la abre, pulsa «Play» (a los 2,5 s y a los 4 s, mientras
  arranca) y vuelve sola a AlHiit (unos 4,6 s). Se ve la app de música un momento
  durante la preparación.
- Último reproductor usado: pulsa «Play» del sistema, como el botón de unos
  auriculares, sin abrir nada.
- Botón «Probar» en Ajustes para comprobarlo sin empezar un entreno.

Limitaciones: no elige playlist (continúa lo último que reprodujera esa app);
depende de que la app acepte la orden «Play». La vuelta automática a AlHiit
puede no funcionar en algunos móviles por las restricciones de Android para
abrir apps desde segundo plano. Pendiente de probar en el móvil.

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
flutter build apk --release --build-number=4 --split-per-abi --android-skip-build-dependency-validation
```

- Subir `--build-number` (y la versión en `pubspec.yaml` si se quiere) en cada
  versión nueva para que se instale como actualización.
- Compilar siempre con `--split-per-abi`: la APK arm64 de la 1.2.0 tiene
  versionCode 2003 (2000 + build) y una APK universal posterior, con un número
  menor, no se instalaría encima.
- `--android-skip-build-dependency-validation`: con Flutter 3.47 hace falta porque el
  proyecto usa Android Gradle Plugin 8.9.1 y esa versión de Flutter pide 8.11.1.
- Al compilar, Flutter puede añadir líneas automáticas a `android/gradle.properties`.
- El icono se genera con `tool/icon/brush_a.py` y `dart run flutter_launcher_icons`.
- La fuente con números de ancho fijo se genera con
  `python3 tool/fonts/make_tabular_digits.py <PermanentMarker-Regular.ttf> assets/fonts/PermanentMarker-AlHiit.ttf`.
- Los iconos internos se generan con `python3 tool/icon/brush_icons.py .`
  (crea `assets/fonts/AlHiitIcons.otf` y `lib/core/ui/brush_icons.dart`).

## Código

- `packages/background_hiit_timer/`: copia local de la librería del temporizador
  (MIT, © Abigail Mabe) con la voz en el servicio de segundo plano.
- `lib/core/utils/interval_calculation.dart` (`generateIntervalPlan`): genera los
  intervalos con su ficha (tipo, serie, tanda, parte).
- `lib/core/services/music_player_service.dart` y
  `android/app/src/main/kotlin/com/aker1305/alhiit/MusicPlayers.kt`: música.
- `lib/core/providers/phase_colors_provider.dart`: colores de las fases.
- Tests: `codigo/test/` (27 tests: intervalos, voz, serie asimétrica, migración de
  base de datos, formulario, música y colores).

## Licencia

MIT. Se conserva el aviso de OpenHIIT (© 2023 Abby Mabe) junto al de AlHiit
(`codigo/LICENSE`), como exige esa licencia. En la app figura en
Ajustes → Acerca de → «Basada en OpenHIIT».

## Estado

- Verificado con tests automáticos y análisis estático. Los tests de integración
  (necesitan dispositivo) no se han ejecutado.
- 1.0.0: la música no arrancaba (fallo corregido en 1.2.0).
- 1.2.0 pendiente de probar en el móvil (música, letra en toda la app).
