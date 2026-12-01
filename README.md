# UthMap

Aplicación Flutter de navegación de campus por brújula y GPS, Android primero.
La especificación completa del proyecto está en [`docs/`](docs/).

## 1. Qué es

UthMap guía dentro de un campus universitario sin mapas de pago: calcula en el
propio teléfono la distancia y el rumbo hacia los accesos de cada edificio y
muestra la aguja de la brújula. Usa GPS y magnetómetro reales en Android.

Tras la primera sincronización, el catálogo y las imágenes quedan guardados en
el dispositivo (clave-valor para el catálogo y caché en disco para los medios),
de modo que la app funciona sin conexión. El cálculo de distancia y rumbo es
local; la red se usa para sincronizar el catálogo, descargar los medios y, de
forma opcional, cargar las teselas de OpenStreetMap.

## 2. Modos de navegación

**Modo A (dirigido).** El usuario elige un edificio y la aguja apunta al acceso
transitable más cercano, es decir, a los puntos `ENTRADA_PRINCIPAL` y
`ENTRADA_SECUNDARIA`. Se muestran la distancia en metros, el rumbo y una frase
de orientación por cuadrante. La llegada se declara a
`min(15, radio_cobertura)` metros del acceso y abre la ficha del edificio.

**Modo B (exploración).** Sin destino, se vigilan todos los puntos de cada
edificio, incluido `PERIMETRO`. Cuando la distancia a un punto es menor o igual
que el radio de cobertura del edificio (`radio_cobertura`, 20 m por defecto) se
emite un aviso háptico y una tarjeta. La geocerca se desarma al superar
`radio + 5 m`, de modo que no se repite el aviso mientras se ronda el borde.

Ambos modos usan Haversine con `R = 6 371 000 m`, rumbo inicial por `atan2` y
aguja igual a `(bearing − heading) mod 360`. La lógica pura está en
`lib/core/geo.dart` y `lib/core/geofence.dart`.

## 3. De dónde salen los datos

Los datos vienen de la API Orionis (Laravel), con base
`https://orionis.osoware.com/api/v1`. No hay backend propio.

- `GET /ultima_actualizacion`: comprobación ligera del timestamp remoto.
- `GET /sincronizar_v2`: catálogo completo (edificios, accesos, perímetro,
  categoría y etiquetas). Si el timestamp cambia, el catálogo local se
  reemplaza por completo; no se hace fusión.
- Todas las peticiones son `GET` públicas, sin autenticación, y llevan
  `Accept: application/json` y la cabecera `X-Device-Id` con un UUID v4
  generado en el primer arranque y persistido en el dispositivo.
- Un 429 se reintenta una sola vez y solo si `Retry-After` es de 2 segundos o
  menos. En cualquier otro caso se lanza `RateLimitedException` y el repositorio
  devuelve el estado `offline` conservando el catálogo local. El timeout por
  petición es de 10 segundos.
- Si no hay catálogo local, la app usa `assets/data/edificios.json` como
  semilla y respaldo. Ningún fallo de red bloquea la interfaz.

El cliente y la sincronización están en `lib/data/campus_api.dart` y
`lib/data/catalog_repository.dart`.

## 4. Cómo se ejecuta

Requisitos: Flutter con soporte Android y un dispositivo o emulador Android.

```bash
flutter pub get
flutter run -d <dispositivo-android>
```

La URL base ya tiene como valor por defecto `https://orionis.osoware.com/api/v1`.
Para apuntar a otra instancia se usa una variable de compilación:

```bash
flutter run -d <dispositivo-android> \
  --dart-define=ORIONIS_BASE_URL=https://orionis.osoware.com/api/v1
```

Para abrir el mapa directamente con el catálogo incluido, sin pasar por la
pantalla de bienvenida:

```bash
flutter run -d <dispositivo-android> --dart-define=UTHMAP_DEMO=true
```

La app solicita los permisos de ubicación declarados en el manifiesto de
Android. El aviso háptico usa el canal nativo `uthmap/haptics` y el permiso
`android.permission.VIBRATE`.

## 5. Estructura de `lib/`

```text
lib/
  main.dart                  arranque y lectura de UTHMAP_DEMO
  app.dart                   sincronización inicial y ciclo de vida
  core/                      lógica pura, sin Flutter ni sensores
    geo.dart                 Haversine, rumbo, aguja, cuadrantes, filtro
    geofence.dart            histéresis y radio de llegada
    sensor_quality.dart      FixGate, declinación, log de sensores
    haptics.dart             puerto y canal `uthmap/haptics`
  data/                      modelos, red y persistencia
    models.dart              edificio, coordenadas 1:N, catálogo
    catalog_v2_mapper.dart   mapeo del payload v2 a los modelos
    catalog_repository.dart  catálogo local, semilla y syncRemote()
    campus_api.dart          cliente HTTP de Orionis
    media_cache.dart         caché de fotos y videos remotos
    sensor_prefs.dart        declinación persistida
    device_id.dart           UUID de dispositivo persistido
  state/
    navigation_controller.dart  estado de navegación y sensores
    nav_state.dart              tipos de modo y estado
  ui/
    theme.dart, welcome_screen.dart, navigation_screen.dart,
    directory_screen.dart, detail_screen.dart, credits.dart
    widgets/                 primitives, isometric_map, nav_sheet,
                             sensor_panel, video_sheet, osm_map_view,
                             building_photo
android/app/src/main/kotlin/com/example/uthmap/MainActivity.kt
                             canal nativo de vibración `uthmap/haptics`
```

## 6. Verificación

```bash
dart format .
flutter analyze
flutter test
```

- `dart format .` deja el código formateado.
- `flutter analyze` no reporta issues.
- `flutter test` ejecuta 139 pruebas y termina en verde.

La validación funcional se hace en un dispositivo físico Android. El emulador
no aporta magnetómetro, así que no sirve para comprobar la brújula.

## 7. Limitaciones conocidas

- **Brújula:** el teléfono de pruebas (SM-A065M) no soporta *rotation vector* y
  carece de giroscopio; sin ese hardware no se puede medir la desviación
  estándar (σ) de la brújula. Sirve para validar interfaz, sincronización,
  medios y geocercas con GPS, no para medir σ < 5°.
- **Declinación:** se aplica 0° por defecto. La declinación real debe fijarse en
  campo, del orden de 7–8° en Hermosillo; el panel de sensores permite
  introducirla y la guarda en el dispositivo.
- **Avisos hápticos:** se emiten por el canal nativo `Vibrator` con
  `VibrationEffect` porque `performHapticFeedback` no está soportado en ese
  modelo (`mIsHapticSupported = false`), mientras que el motor sí vibra. El
  framework sigue como respaldo cuando el canal no está disponible.
- **Video remoto:** `url_video` llega `null` en el payload actual, así que la
  reproducción de video remoto no es verificable. No hay videos locales en
  `assets/`.
- **Edificios sin coordenadas:** los edificios que no traen coordenada central,
  accesos ni perímetro se excluyen del catálogo navegable y se cuentan en
  `Catalog.skipped`.
- **Mapa OpenStreetMap:** requiere conexión a internet y es un complemento del
  mapa isométrico, no un sustituto. La navegación y el catálogo no dependen de
  él.
- **Plataforma:** solo Android está validado. Las dependencias son
  multiplataforma, pero iOS y escritorio no se verificaron; el canal nativo de
  vibración es específico de Android y fuera de él se usa el respaldo del
  framework (`HapticFeedback`).
