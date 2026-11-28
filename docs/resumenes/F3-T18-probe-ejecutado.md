# T18 — Probe de hápticos ejecutado: veredicto y decisión (2026-11-28)

## Precondición
GC-3 dejó el árbol limpio (`51164b8` + `3b8e243`) y `version: 1.0.0+2`, para que el APK del probe se
distinga de builds anteriores (el falso positivo de T15).

## Cómo se llegó al dispositivo
El USB no llegó a funcionar en dos intentos: Windows no listaba ningún nodo del teléfono (ni MTP ni
ADB), así que no era autorización sino enlace físico. Se pasó a depuración inalámbrica. Dos trampas
reales por el camino:
- `adb connect` falló primero porque el puerto usado era el de *emparejamiento*, que se cierra al
  consumirse el código; el teléfono mostraba "asegúrate de que estés en la misma red" como mensaje
  engañoso.
- La fuente de verdad del puerto correcto es `adb mdns services` (`_adb-tls-connect._tcp`), no la
  memoria ni el `:5555` por defecto.

## Ejecución
`SM-A065M`, Android 16 (SDK 36), `192.168.0.105:36701`, `3b8e243` / `1.0.0+2`. Baseline de
`dumpsys vibrator_manager` con **0** rastros de `com.example.uthmap`; 8 marcas `PROBE` + `PROBE fin`.

## Veredicto
| Llamada | Constante | Resultado |
|---|---|---|
| `lightImpact` ×3 | `1` (VIRTUAL_KEY) | `ignored_unsupported`, `played: null` |
| `heavyImpact` ×3 | `6` (CONTEXT_CLICK) | `ignored_unsupported`, `played: null` |
| `HapticFeedback.vibrate()` | — | sin entrada en el servicio |
| `SystemSound.play(alert)` | — | sin entrada (coherente con D-41) |

Lectura: el camino de hápticos de Flutter está muerto en este terminal, y no por falta de motor — el
motor vibra con `VibrationEffect` + usage `TOUCH` (D-43). Además de la prueba, dos datos de contexto:
el móvil tenía `TOUCH = OFF` e `IME = OFF` en intensidades, y `capabilities = []`,
`supportedEffects = []`, `mIsHapticSupported = false`.

## Decisión (GB, 2026-11-28)
**D-48** · Canal nativo `Vibrator` con `VibrationEffect`, sin dependencias nuevas. Corolario inmediato:
falta `android.permission.VIBRATE` en el manifiesto; sin él `vibrate()` lanza `SecurityException` y
el resultado sería el mismo silencio por otra causa. Qué `usage` usar no se adivina: se mide en
dispositivo (D-49).

## Lo que queda
T19a (canal + port Dart con fallback, sin cablear) → T19b (probe de usos en device) → T19c (cableado
de `_alert`/llegada con el `usage` ganador) → validación en G5b.
