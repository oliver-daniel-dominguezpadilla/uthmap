# 10 — Guía de livecoding: preguntas capciosas y respuestas defendibles

Material de preparación para la exposición del proyecto final. Cada respuesta se apoya en código real del
repositorio (ancla citada) o en una decisión registrada en `STATE.md`. **Regla de oro para la defensa: si
algo no está medido, se dice que no está medido y se explica por qué.** Inventar un número en vivo cuesta
más que reconocer una limitación con su causa técnica.

## A. Geodesia y aguja

**1. ¿Por qué Haversine y no la distancia plana (Pitágoras sobre grados)?**
Porque la distancia plana ignora la convergencia de meridianos: a la latitud del campus (29°) un grado de
longitud mide ~97 km frente a 111 km de latitud, y el error crece con la distancia. Haversine es exacta
sobre la esfera con R = 6 371 000 m, es una fórmula cerrada sin iteración y basta para distancias de
cientos de metros. Ancla: `lib/core/geo.dart` → `haversineM`.

**2. ¿Cuál es la diferencia entre distancia geodésica y la proyección local que usa el mapa?**
Son dos cosas distintas y a propósito. La navegación usa `haversineM` (metros reales sobre la esfera). El
dibujo del mapa isométrico usa `projectToCampus`, una proyección equirectangular local (metros al este y al
norte respecto a un origen) porque solo necesita una deformación despreciable en el recinto. Mezclarlas
sería un error: la app muestra la distancia de Haversine y dibuja con la proyección. Ancla:
`projectToCampus`, `metersPerDegLngAt`.

**3. ¿Por qué `atan2` y por qué se normaliza dos veces?**
`atan2(y, x)` devuelve el azimut en (−π, π] y resuelve los cuatro cuadrantes sin casos especiales, cosa que
`atan(y/x)` no hace. El resultado en grados puede ser negativo, y Dart conserva el signo de `%` con
divisores positivos, así que `normalizeDegrees` aplica `((v % 360) + 360) % 360`. Sin esa doble operación la
aguja aparecería en −90° y las comparaciones de cuadrante fallarían. Ancla: `initialBearingDeg`,
`normalizeDegrees`.

**4. La aguja es `(bearing − heading) mod 360`. ¿Qué pasa cuando el rumbo cruza 359° → 0°?**
Nada visualmente: el módulo mantiene el resultado en [0, 360) y el filtro pasa-bajas no interpola sobre la
recta numérica sino con `shortestDeltaDeg`, que lleva la diferencia a (−180, 180]. Así un salto de 359° a 1°
se trata como 2° y no como 358°, que es lo que produciría un giro completo de la aguja. Ancla:
`needleAngleDeg`, `shortestDeltaDeg`, `LowPassAngle.filter`.

**5. ¿Los límites de cuadrante son inclusivos o exclusivos? Demuéstralo con 45°.**
Exclusivos hacia abajo salvo en el borde inferior del primer rango. `quadrantLabel` devuelve «Al frente» si
`angle >= 315 || angle < 45`; por tanto **45.0° exacto cae en «A tu derecha»**, 135° en «A tus espaldas», 225°
en «A tu izquierda» y 315° vuelve a «Al frente». Está fijado con vectores en `test/core_test.dart`.

**6. Si el usuario está justo encima del destino, ¿qué bearing da?**
Es un caso degenerado: con Δ≈0 el `atan2(0, 0)` de la fórmula devuelve 0, es decir «al frente», y la
distancia es ~0 m. En la práctica el filtro de llegada actúa antes: al cruzar `min(15, radio)` m se abre la
ficha y la aguja deja de ser la información relevante. Se acepta el valor 0 en lugar de introducir un caso
especial que rompería la pureza de la función.

## B. Sensores, calibración y calidad de la señal

**7. ¿Por qué el filtro arranca con un valor sembrado y luego se desactiva?**
El seed (`_filter.reset(278)`) es **solo para la demo simulada**, donde el rumbo es ficticio y conviene que
la aguja tenga una posición inicial estable. Al activar sensores reales (`_compassSeedPending`), la primera
lectura del magnetómetro fija el rumbo directamente y el seed se descarta: con el seed puesto, el rumbo real
tardaba decenas de muestras en alcanzar el valor verdadero y se percibía como «la brújula no gira». Es la
causa raíz del bug de T17 (D-38). Ancla: `_ingestCompass`, `_reset`.

**8. ¿Cómo se aplica la declinación magnética y por qué no se hardcodea?**
Se aplica sobre la lectura **cruda** del magnetómetro (`applyDeclinationDeg`) y después pasa por el filtro, no
al revés. No se hardcodea porque la declinación depende de la ubicación y de la fecha: en Hermosillo es del
orden de 7–8° este, y con 0° la aguja apunta sistemáticamente desplazada. El valor se persiste en
`uthmap.declination.v1` y se ajusta en el panel de sensores en pasos de 1° dentro de ±30°. Ancla:
`setDeclinationDeg`, `_clampDeclination`.

**9. ¿Qué impide que un fix de GPS basura mueva la posición?**
`FixGate` (`lib/core/sensor_quality.dart`) rechaza por precisión y por salto: descarta lecturas con
`accuracy > 30 m` y aplica `distanceFilter` de 2 m. Tras tres rechazos consecutivos el estado pasa a
`noSignal` y la geocerca se pausa, en lugar de mover la referencia con datos malos. El umbral 30 m es una
decisión explícita (D-39): bajarlo o pasar a `LocationAccuracy.best` exige volver a medir en campo.

**10. ¿Por qué la geocerca del Modo B puede quedarse «pegada» a un edificio con radios solapados?**
Porque solo hay un edificio cercano activo a la vez: `_evaluateGeofence` mantiene `_nearby` y no lo libera
hasta que la distancia supera `radio + 5 m`. Si dos edificios se solapan, el segundo no alerta hasta que el
usuario sale del primero. Es una limitación conocida y consciente (evita ráfagas de avisos); la alternativa
—seguimiento por edificio— está anotada como mejora, no como defecto oculto. Ancla: `_evaluateGeofence`.

**11. ¿Cómo se evita que la geocerca avise repetidamente al rondar el borde?**
Histéresis asimétrica: se entra con `distancia <= radio` y se sale con `distancia > radio + 5`. Con un único
umbral, el ruido del GPS haría oscilar el estado y el aviso sonaría en bucle. La histéresis se prueba como
función pura en `test/core_test.dart` (`geofenceInside`). Ancla: `lib/core/geofence.dart`.

**12. ¿Por qué llegada = `min(15, radio_cobertura)` y no 15 m fijos?**
Porque un edificio con cobertura pequeña (por ejemplo 12 m) quedaría «alcanzado» desde fuera de su propia
geocerca si se usaran 15 m fijos: la app diría «llegaste» antes de entrar al radio que define el edificio.
El mínimo es un invariante del proyecto, no una preferencia. Ancla: `arrivalRadiusM`.

## C. Avisos hápticos

**13. ¿Por qué no usan sonido?**
Porque el sonido previsto inicialmente (`SystemSound.play(SystemSoundType.alert)`) es API de iOS y en Android
no hace nada: el aviso «sonoro» nunca existió en el teléfono (D-41). Además el usuario pidió un aviso
discreto para la llegada. Hoy: llegada = dos pulsos `usage: NOTIFICATION` de 40 ms separados 120 ms;
geocerca = un pulso `usage: ALARM` de 120 ms, sin sonido. Ancla: `_arrivalHaptic`, `_alert`.

**14. ¿Por qué un canal nativo si Flutter ya trae `HapticFeedback`?**
Porque en el teléfono de pruebas `performHapticFeedback` (el camino que usa Flutter) devuelve
`ignored_unsupported`: el sistema reporta `mIsHapticSupported = false`, aunque el motor físico sí vibra. La
evidencia está en `dumpsys vibrator_manager`: las llamadas del framework salen `ignored_unsupported` y
`VibrationEffect` con `usage` explícito sale `finished`. Se conserva `HapticFeedback` como fallback en
entornos sin canal. Ancla: canal `uthmap/haptics` en `android/app/src/main/.../MainActivity.kt`, D-43/D-48.

**15. ¿Por qué `notification` y `alarm` y no `touch`?**
Se midió (T19b): con `TOUCH = OFF` en los ajustes del sistema, el pulso sale `ignored_for_settings`;
`notification` y `alarm` salen `finished` en ese mismo teléfono. Elegir `touch` «porque suena razonable»
reintroduce el bug por configuración del usuario. Ancla: D-49, D-51.

**16. ¿Y si el usuario tiene el teléfono en silencio o la vibración desactivada?**
No hay aviso. Es una dependencia del sistema operativo que no se puede saltar sin audio propio, y el aviso
**visual** (ficha que se abre, mensaje en pantalla) está siempre presente porque el diseño no depende del
háptico para comunicar.

## D. Datos, red y funcionamiento sin conexión

**17. ¿Por qué una sola clave de almacenamiento para todo el catálogo?**
Porque permite un reemplazo atómico: se escribe una única vez y el catálogo pasa de viejo a nuevo sin estado
intermedio. Con una clave por edificio, un corte de energía a mitad de sincronización dejaría medio catálogo
viejo y medio nuevo. Clave: `uthmap.catalogV2.v1`. Ancla: `CatalogRepository.syncRemote`.

**18. ¿Cómo sabe la app si debe descargar?**
Pregunta primero `/ultima_actualizacion` y compara la marca de tiempo con la guardada; si coincide, termina
sin descargar. La fuente de verdad es el reloj del servidor, no el del teléfono. Ancla:
`lib/data/campus_api.dart`, `CatalogRepository.syncRemote`.

**19. ¿Qué pasa exactamente con un HTTP 429?**
Reintento único y solo si `Retry-After` es ≤ 2 s; si no, excepción tipada (`RateLimitedException`) que el
repositorio convierte en estado `offline` con el catálogo local intacto. Nunca se propaga una excepción cruda
a la interfaz: el invariante es que un 429 no bloquea la app. Sin backoff exponencial ni reintento de 5xx,
porque el arranque debe estar acotado. Ancla: `CampusApi`, D-30.

**19 bis. ¿Y si el servidor responde `success: true` con la lista de edificios vacía?**
También se trata como respuesta no válida: el catálogo mapeado queda sin edificios, y en ese caso el
repositorio **no persiste nada**, no actualiza el timestamp y devuelve `offline` con el catálogo local
intacto. Sin esa guardia, una respuesta vacía habría borrado el catálogo del dispositivo y la app se
quedaría sin datos hasta la siguiente sincronización, que es justo lo contrario del invariante offline.
Ancla: `CatalogRepository.syncRemote` (guardia `catalog.buildings.isEmpty`),
`test/catalog_repository_sync_test.dart`.

**20. ¿Por qué la app funciona sin red y el mapa OSM no?**
El catálogo y las fotos se cachean tras la primera sincronización, así que directorio, fichas y navegación
son 100 % locales. Las teselas de OpenStreetMap se descargan al vuelo y por tanto sí requieren conexión: es
un complemento, no el mecanismo principal. Declararlo así es preferible a prometer un offline que no existe
para mapas. Descartado además Google Maps por licencia y coste; la captura de campo con puntos GPS se usó
solo como referencia interna, nunca embebida en la app.

**21. ¿Por qué el catálogo no se guarda cifrado, como el proyecto de referencia?**
Porque el contenido es información pública de consulta (nombres, horarios, dependencias) y el cifrado solo
añadiría una dependencia y un coste de acceso por lectura. La misma estructura **sí** exigiría almacén
cifrado para credenciales, y así se documenta como exclusión consciente.

**22. ¿Qué pasa con los edificios que no traen coordenadas?**
Se excluyen del catálogo navegable y se cuentan en `Catalog.skipped`. No se inventan posiciones: un edificio
sin ningún punto no puede alimentar ni la aguja ni el mapa, y `mainEntrance` pasó a ser nullable para el caso
más frecuente (perímetro sin accesos declarados). Ancla: D-20, D-21, D-35.

## E. Pruebas y proceso

**23. ¿Por qué las pruebas de widget no usan `pumpAndSettle`?**
Porque la pantalla tiene animaciones continuas (aguja, ticker de la demo): `pumpAndSettle` esperaría a que no
haya frames pendientes y agotaría el tiempo. Se usan bombas explícitas de 10–12 × 100 ms y
`rootBundle.loadString(..., cache: false)` para que el catálogo se relea en cada test.

**24. ¿Cuántas pruebas hay y qué prueban?**
**139**, en verde, con `flutter analyze` sin advertencias. Cubren geodesia con vectores manuales, rumbo,
aguja, normalización y cuadrantes, filtro de calidad de posiciones, geocercas con histéresis, el analizador
del payload real con sus invariantes, el cliente HTTP (429, timeout, cabecera `X-Device-Id`), el repositorio y
su sincronización (incluido que un payload con `data: []` **no** borra el catálogo local), la caché de medios,
el canal de hápticos con fallback inyectado y los widgets en pantalla pequeña (360×800).

**25. ¿Qué se validó en dispositivo y qué no?**
Validado: instalación y arranque, sincronización con la API real, mapa OSM, degradación de video, overflow
del panel, excepción de acceso inexistente, avisos hápticos por el canal nativo (dos entradas `usage:
NOTIFICATION` en `dumpsys`) y la pantalla de sensores. **No validado**: la reproducción de video remoto (el
payload trae `url_video: null`), la estabilidad numérica de la brújula (σ < 5°) porque el teléfono de pruebas
no soporta *rotation vector*, y la geocerca caminando en campus con evidencia registrada.

## F. Preguntas trampa

**26. «Entonces la brújula no funciona, ¿verdad?»**
La brújula funciona cuando el dispositivo tiene magnetómetro utilizable. En el SM-A065M el plugin cae a
acelerómetro + magnetómetro y reporta `unreliable` de forma continua. El código está preparado para ese caso:
muestra «sin calibrar», no inventa un rumbo y la app sigue siendo usable con GPS. El criterio σ < 5° no se ha
medido porque exige un terminal con giroscopio; el protocolo de medición está escrito en `docs/08` §3
(12 lecturas en 60 s), listo para ejecutarse.

**27. «¿Por qué no usaron Firebase / un backend propio?»**
Porque el servicio institucional Orionis ya entrega el catálogo y el proyecto no necesita escritura ni
autenticación. Añadir un backend habría sumado coste, latencia y un punto de fallo sin resolver ningún
requisito. El cliente consume un archivo, no un servicio en línea permanente.

**28. «¿Se puede usar en iOS?»**
El código no tiene dependencias incompatible con iOS (geolocator, flutter_compass, flutter_map, video_player
son multiplataforma), pero solo se validó en Android. La declaración honesta es: Android verificado, iOS
sin verificar. El canal nativo de vibración es específico de Android y en iOS cae al fallback de framework.

## G. Dos puntos que conviene defender en la exposición

1. **No se usó almacén cifrado** como en el proyecto de referencia porque el catálogo es público; si se
   pidiera explícitamente, el cambio es una dependencia y una justificación de coste, no un rediseño.
2. **La app funciona sin red por diseño** y el mapa de OpenStreetMap se declara como complemento que sí
   requiere conexión, en lugar de prometer un offline que no cumple.
