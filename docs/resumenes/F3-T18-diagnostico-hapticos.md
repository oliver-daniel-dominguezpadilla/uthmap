# F3 · T17–T18 — Diagnóstico de brújula y hápticos sin salir al campus

**Fecha:** 2026-11-26 · **Fase:** F3 · **Estado:** T17 cerrada · T18 aparcada (pendiente)

## Objetivo
Separar, con el móvil en casa, las tres causas del fallo de campo del 2026-11-24: build obsoleto, ausencia de
magnetómetro en el SM-A065M o vibración del sistema desactivada. Sin salir al campus y sin tocar `lib/`.

## Qué cambió
- Solo documentación: `docs/STATE.md` (T17, T18, D-43, D-44), `docs/08-verificacion-campo.md` §7 y este resumen.
- **Cero cambios en `lib/`, `test/`, `pubspec.yaml` o `android/`.** No se delegó al Operador.

## Evidencia recogida
- Build: `assembleDebug` desde `f5e8f40` (incluye T17), instalado en `R8YX90HW4CP`, `flutter run` con
  `--dart-define=ORIONIS_BASE_URL=https://orionis.osoware.com/api/v1`.
- Logcat: `FlutterCompass: Rotation vector sensor not supported`, `SensorManager: registerListener :: 1, bma5xy`
  seguido de `sensor or listener is null`.
- `Ver log` (40 líneas): `fix ok` continuos (`d` 2.2–15.7 m), ciclos `sensores en pausa` → `en marcha`,
  **ninguna** entrada `brújula`.
- `settings`: `haptic_feedback_enabled=1`, `keyboard_vibration_enabled=1`, intensidades 4–5.
- `dumpsys vibrator_manager`: `mIsHapticSupported=false`, motor `MOTOR_COIN_DC`, `capabilities=[]`,
  `hapticEngine=false`; `performHapticFeedback` de `VIRTUAL_KEY`/constantes Samsung → `ignored_unsupported`.
- Prueba en dispositivo del humano: **el teclado vibra** al teclear; honeyboard lo hace vía
  `VibrationEffect` + usage `TOUCH` → `finished` (45–55 ms).

## Decisiones
- **D-43** (corregida respecto de la primera lectura): no hay hápticos de *framework*, pero el motor sí vibra.
  `HapticFeedback.*` de Flutter usa el camino no soportado → **probablemente no-op, sin probar desde la app**.
- **D-44**: GD aprobada por el humano para añadir `integration_test` (paquete del SDK) y un probe que dispare
  `lightImpact`/`heavyImpact` en el móvil. **No ejecutada:** el humano aparcó el trabajo.

## Verificación real
No se ejecutaron `flutter analyze` ni `flutter test` por ausencia de cambios de código; la suite sigue en
**128/128** del commit `f5e8f40`. La evidencia es de dispositivo (`adb`/`dumpsys`/panel de sensores).

## Pendientes
1. Ejecutar el probe de hápticos: gated por D-44. Comando previsto:
   `flutter test integration_test/haptics_probe_test.dart -d R8YX90HW4CP` + `dumpsys vibrator_manager | findstr /i uthmap`.
2. Con el resultado, cerrar T18: si `finished` → sin cambios; si `ignored_unsupported` → audio (GD) o canal
   `Vibrator` con usage `TOUCH` (GB).
3. G5σ: exige terminal con giroscopio (D-36). G5b: salida al campus. T07-video: bloqueado por backend.

## Riesgos abiertos
- El aviso de llegada y la geocerca de Modo B pueden ser mudos en terminales como el SM-A065M aunque el código
  sea correcto; sin el probe no hay veredicto.
- `SystemSound` sigue siendo no-op en Android (D-41).

## Para retomar (leer en este orden)
1. `docs/STATE.md` — tablero y D-43/D-44. **Obligatorio.**
2. `docs/08-verificacion-campo.md` §1 y §7 — preflight y limitaciones. **Obligatorio** para volver a campo.
3. `docs/05-workflow.md` — plantilla de tarea/reporte. Solo si se delega el probe.
4. `lib/state/navigation_controller.dart` líneas 433/436 y 494/495 — los cuatro puntos que usan hápticos. Solo si aplica.
