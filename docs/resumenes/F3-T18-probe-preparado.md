# F3 · T18 — probe de hápticos preparado y aparcado (2026-11-27)

**Fecha:** 2026-11-27 · **Tarea:** T18 (parcial: preparación, sin ejecución) · **Puerta:** ninguna nueva; G5 sigue en curso.

## Objetivo
Retomar el trabajo pendiente con un orden que evite cuellos de botella y falsos positivos, y dejar el
probe de hápticos listo para ejecutar en el SM-A065M.

## Qué cambió (archivos)
- `docs/08-verificacion-campo.md` — tres correcciones al protocolo de campo:
  1. Preflight nuevo punto 7: **procedencia del build** (`git rev-parse --short HEAD`, `git status --short`
     vacío, `version` de `pubspec.yaml`, desinstalar `com.example.uthmap` antes de `flutter run`). Un bloque
     sin commit no cuenta como evidencia.
  2. §3 G5σ: σ se calcula sobre `Orientación N°` del panel en modo Real (12 lecturas cada 5 s), con la regla
     de desenrollado 359→0; `Brújula ±X°` es la exactitud del sensor; la aguja usa el rumbo filtrado.
  3. §7: se corrige la afirmación falsa "el panel no muestra rumbo numérico" — sí lo muestra, así que σ es
     medible a mano y no hace falta instrumentación ni reabrir G2.
- `pubspec.yaml` — `integration_test` (sdk: flutter) bajo `dev_dependencies`. Ningún paquete de pub.dev.
- `integration_test/haptics_probe_test.dart` — nuevo. Dispara `lightImpact` ×3, `heavyImpact` ×3, `vibrate`
  y `SystemSound.alert`, con 1500 ms entre disparos y marcas `PROBE t=<iso> accion=<nombre>`. No afirma que
  vibra: solo comprueba que las llamadas no lanzan. El veredicto sale de `dumpsys vibrator_manager`.
- `docs/STATE.md` — D-45 y estado de T18.

## Decisiones
- **D-45** · Orden P1→P4: T18 (probe) → G5b-lite en SM-A065M → G5σ + filtro α en terminal con giroscopio →
  remate DOC-01. Guardas anti-falso-positivo: commit anotado por bloque y σ medida con el panel actual.
- iPhone **no** sirve para G5σ: host Windows, sin target iOS y G5σ está definida sobre el stack Android (D-36).

## Verificación real (estado exacto)
- **NO ejecutado:** `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, `flutter devices`,
  el probe y el `dumpsys`. La delegación se interrumpió justo después de escribir los dos archivos.
- Por tanto: la suite **no está confirmada en 128/128 desde estos cambios** y `pubspec.lock` puede estar
  desactualizado. Primera tarea al retomar: `flutter pub get && flutter analyze && flutter test`.

## Pendientes
1. Verificar el árbol (paso anterior) y corregir lo que salga; es lo único que bloquea dar el probe por bueno.
2. Ejecutar T18 en el SM-A065M: `adb logcat -c`, `flutter test integration_test/haptics_probe_test.dart -d <id>`,
   `adb shell dumpsys vibrator_manager` antes/después y buscar `com.example.uthmap` (`finished` vs `ignored_unsupported`).
3. Con el veredicto: si `HapticFeedback` es no-op → audio real (GD) o canal `Vibrator` nativo con usage `TOUCH` (GB).
4. P2 G5b-lite, P3 G5σ (sin terminal con giroscopio), P4 remate DOC-01.
5. Commit del bloque cuando se cierre (GC, lo ejecuta el humano): `pubspec.yaml`, `pubspec.lock`,
   `integration_test/` y los cambios de `docs/`.

## Riesgos abiertos
- Árbol **ya no limpio** respecto a `f5e8f40`. Si se compila antes de verificar, un fallo de resolución de
  `integration_test` se confundiría con un bug de campo.
- Conclusión prematura desde `dumpsys` sin el baseline previo: el dumpsys arrastra registros ajenos.

## Para retomar (leer en este orden)
1. `docs/STATE.md` — fila T18 y D-43…D-45 (obligatorio).
2. `docs/08-verificacion-campo.md` §1.7, §3 y §7 (obligatorio para el bloque de campo).
3. `integration_test/haptics_probe_test.dart` (obligatorio antes de tocar el probe).
