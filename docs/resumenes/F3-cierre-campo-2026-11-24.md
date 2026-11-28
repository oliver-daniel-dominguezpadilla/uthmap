# Bloque 2026-11-24 — cierre de campo, T15–T17 y commit GC-2

**Fecha:** 2026-11-24 · **Fase:** F3 (verificación de campo) · **Estado:** bloque cerrado y pusheado (`f5e8f40`)

## Objetivo
Cerrar los defectos que aparecieron al probar la app en el campus y dejar el árbol versionado con
`docs/` dentro del repo (D-29), sin tocar el wireframe.

## Qué cambió
- `lib/state/navigation_controller.dart`: primera lectura real de brújula fija el rumbo
  (`_compassSeedPending` + `_filter.reset`), log único `brújula · arranque N°`; `_arrivalHaptic()`
  (doble `lightImpact` a 120 ms, sin sonido) para la llegada Modo A; `_alert()` queda solo en Modo B.
- `test/navigation_sensors_test.dart`: mock de `SystemChannels.platform` y 6 tests nuevos (128/128).
- `docs/08-verificacion-campo.md`: protocolo G5σ/G5b/T07, captura de evidencia y comandos de D-29.
- `docs/STATE.md`: T15–T17, D-37…D-40, GC-2.
- `.gitignore` (humano): fuera `docs` y `\docs`; entran `campo-*.txt`, artefactos de Gradle
  (`android/build/`, `.kotlin/`, `.gradle/`, `captures/`), firma (`*.jks`, `key.properties`,
  `local.properties`) y `.env*`.

## Decisiones
- **D-37** llegada silenciosa con doble impacto ligero; **D-38** seed 278° solo para la demo;
  **D-39** `FixGate` se queda en 30 m; **D-40** `AGENTS.md` se versiona (estaba trackeado) y se
  sacan del índice los artefactos de Gradle; **D-41** `SystemSound.alert` es no-op en Android, los
  avisos quedan en háptico (T18).
- **T15** cerrada como artefacto de build obsoleto: el APK instalado era anterior a T13, cuyo
  `mainEntrance` lanzaba `Bad state: No element`. El mapa OSM abre bien con el build actual.
- **T16** reclasificada: no era "el mapa no se mueve" sino imprecisión de GPS (límite, no bug).

## Verificación real
- `dart format .` sin cambios · `flutter analyze` → `No issues found!` (82 s) · `flutter test` → **128/128**.
- `git commit -f5e8f40`, 32 archivos, +1687/−219; `git push origin main` → `ee76df2..f5e8f40`.
- En dispositivo (build actual): mapa OSM usable; **T17 reprobó** (aguja inmóvil, sin aviso).

## Pendientes
1. **T17 reprobada en teléfono y reabierta como T18:** aguja inmóvil y llegada sin aviso; falta el log
   de `brújula` para separar build viejo / sin eventos / vibración del sistema apagada (D-41).
2. **T07/G6:** video remoto bloqueado (`url_video: null` en los 5 edificios); OSM verificado; α pendiente.
3. **G5σ:** exige terminal con *rotation vector* (el SM-A065M no lo tiene, D-36).
4. **G5b/G3/G4:** caminar el protocolo de `docs/08`.

## Riesgos abiertos
- Build de Gradle/Kotlin frágil en este equipo: dos comandos `flutter` en paralelo lo llevaron a
  1411 s. Regla: una sola invocación `flutter` a la vez.
- La captura de Google Maps queda en disco pero ignorada por git (contenido de terceros, D-32).

## Para retomar
- `docs/STATE.md` — obligatorio. · `docs/08-verificacion-campo.md` — obligatorio antes de salir a campo.
- `lib/state/navigation_controller.dart` §`_ingestCompass`/`_handleArrival` — solo si se revisa T17.
