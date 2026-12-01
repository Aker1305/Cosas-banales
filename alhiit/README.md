# AlHiit

<img src="icono.png" width="160" alt="Icono de AlHiit: A roja a brochazos sobre negro">

Temporizador de intervalos para uso personal. Empezó como una versión de
[OpenHIIT](https://github.com/a-mabe/OpenHIIT) (licencia MIT, © Abby Mabe) y se ha
modificado con:

- Interfaz completa en español de España, incluida la notificación del temporizador.
- Anuncios por voz de series y tandas («Serie 2 de 4. Tanda 3 de 8.»).
  - Funcionan con la pantalla bloqueada y en segundo plano.
  - Bajan el volumen de Spotify u otras apps mientras hablan.
  - Se activan o desactivan en Ajustes → Anuncios por voz.
- **Serie asimétrica** (opcional, desactivada por defecto): divide cada tanda en
  partes de distinta duración, p. ej. 30/20/10 s. Ver más abajo.
- Nombre «AlHiit» e icono propio: una A roja pintada a brochazos sobre negro
  (generado con `codigo/tool/icon/brush_a.py`), también en la notificación.
- Identificador propio (`com.aker1305.openhiit_es`), de modo que se instala junto a
  la OpenHIIT oficial. No se cambia al renombrar la app, para que las versiones
  nuevas se instalen encima de las anteriores sin perder los temporizadores.
- En Ajustes → Acerca de figura «Basada en OpenHIIT», como pide su licencia MIT.

Terminología: **serie** = una vuelta completa del bloque; **tanda** = cada intervalo
de trabajo dentro de la serie; **parte** = cada tramo de una tanda en la serie
asimétrica.

## Estructura del entrenamiento

Editor del temporizador → General:

| Campo | Qué hace |
|---|---|
| Tandas por serie | Nº de intervalos de trabajo en cada serie. |
| Trabajo | Duración de cada tanda (con serie asimétrica, el total de sus partes). |
| Descanso entre tandas | Opcional. 0 = las tandas van seguidas. |
| Repeticiones de la serie | 0 = una serie; 3 = 4 series en total. |
| Descanso tras cada serie | Opcional. Se hace después de cada serie, también de la última. |

Ejemplo: 3 tandas asimétricas seguidas, 30 s de descanso y todo 3 veces →
Tandas 3, Descanso entre tandas 0, Repeticiones 2, Descanso tras cada serie 30 s.
Si «Descanso tras cada serie» es 0, las series se separan con el descanso entre
tandas (como en OpenHIIT) y no hay descanso al final.

## Serie asimétrica

Editor del temporizador → General → interruptor «Serie asimétrica» (debajo de
«Trabajo»).

- Cada parte tiene una duración en segundos y un nombre opcional («Sprint»…).
- El tiempo de **Trabajo** es el total de la tanda. Si las partes suman menos,
  lo que falta se añade como una última parte; si suman más, no deja guardar.
- **Pausa entre partes**: opcional (0 = seguidas). Es tiempo extra, no cuenta en
  el total.
- Voz: en la primera parte dice la serie y la tanda y luego «Sprint, 30 segundos»;
  en las siguientes, solo el nombre (o «Parte 2 de 3») y la duración. En el descanso
  de serie dice «Descanso. Siguiente: serie 2 de 3.» y, tras la última, «Descanso final.».
- En el entrenamiento la barra superior muestra «2 de 4 · parte 1/3». Cada cambio
  de parte suena con el sonido de trabajo; cada pausa, con el de descanso.
- Se guarda con el temporizador (base de datos versión 9) y se incluye al
  exportar/importar. Los temporizadores anteriores quedan con la opción apagada.

## Contenido

| Carpeta | Qué es |
|---|---|
| `apk/` | APK listo para instalar (`AlHiit-1.7.0-b62.apk`) y su SHA-256. |
| `codigo/` | Código fuente completo, listo para compilar. |
| `icono.png` | Icono a 1024 × 1024 px. |
| `parches/` | Los 9 cambios sobre OpenHIIT original, como parches de git. |

## Instalar

1. Descargar `apk/AlHiit-1.7.0-b62.apk` en el móvil y abrirlo.
2. Permitir «Instalar apps desconocidas» si Android lo pide.
3. Requisitos: Android 7.0 o superior y la voz en español instalada en
   Ajustes → Sistema → Idioma → Salida de texto a voz.

Al actualizar desde una versión anterior («OpenHIIT ES»), la app cambia de
nombre e icono pero conserva los temporizadores. Algunos lanzadores tardan un
poco en refrescar el icono.

## Firma (importante)

El APK está firmado con una clave propia que **no está en este repositorio**
(`openhiit-es.jks`, alias `openhiit-es`). Se guarda aparte, en privado.
Sin esa clave, una versión nueva no se puede instalar encima de la actual:
habría que desinstalar y se perderían los temporizadores no exportados.

## Compilar

Base: OpenHIIT commit `f95cf5028eeb4dd7d5255e28266e4aab540e4585`
(versión 1.7.0+56). El APK b62 se compiló con Flutter 3.47.9 estable.

```bash
cd codigo
# android/key.properties (no se sube al repositorio):
#   storePassword=...
#   keyPassword=...
#   keyAlias=openhiit-es
#   storeFile=/ruta/a/openhiit-es.jks
flutter pub get
flutter test
flutter build apk --release --build-number=63 --android-skip-build-dependency-validation
```

- Subir `--build-number` en cada versión nueva para que se instale como actualización.
- `--android-skip-build-dependency-validation`: con Flutter 3.47 hace falta porque el
  proyecto usa Android Gradle Plugin 8.9.1 y esa versión de Flutter pide 8.11.1.
  Con una versión de Flutter más antigua puede no hacer falta (no comprobado).
- Al compilar, Flutter puede añadir líneas automáticas a `android/gradle.properties`.

## Cambios técnicos

- `packages/background_hiit_timer/`: copia local de la librería del temporizador
  (MIT, © Abigail Mabe, versión 1.2.3) con la voz añadida en el servicio de
  segundo plano (`lib/utils/voice.dart`).
- `lib/features/run_timer/voice/voice_announcements.dart`: genera los textos.
- `lib/core/models/asymmetric_settings.dart`, `interval_info.dart` y
  `lib/core/utils/interval_calculation.dart` (`generateIntervalPlan`): cada
  intervalo se genera con una ficha (tipo, serie, tanda, parte); la lista, el
  editor y la voz usan esa ficha en lugar de adivinar por el nombre.
- `lib/core/utils/display_names.dart`: nombres de intervalos en español; los nombres
  internos («Work», «Rest»…) no cambian, así que los temporizadores guardados siguen
  funcionando.

## Limitaciones conocidas

- Siguen en inglés, porque no son textos de la app: la página web de la Política
  de privacidad (Ajustes → Acerca de; es la web del proyecto original OpenHIIT). Los
  diálogos de permisos los muestra Android en el idioma del móvil.
- Verificado con tests unitarios y análisis estático. Los tests de integración
  (necesitan dispositivo) no se han ejecutado. La b58 está probada en el móvil
  (voz con pantalla bloqueada y con Spotify). La b59 (textos), la b60 (serie
  asimétrica) la b61 (nombre e icono) y la b62 (estructura del entrenamiento) están pendientes
  de probar en el móvil. La migración de la base de
  datos a la versión 9 está probada con SQLite real en tests, no en el móvil.
