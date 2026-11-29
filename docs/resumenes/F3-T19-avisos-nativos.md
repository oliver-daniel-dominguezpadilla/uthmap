# T19 — Avisos nativos: del `no-op` a la vibración real (2026-11-28)

## Punto de partida
T18 quedó con veredicto cerrado: en el SM-A065M, 6/6 impactos de framework salen `ignored_unsupported` y
`vibrate`/`SystemSound.alert` ni llegan al servicio. El motor sí vibra con `VibrationEffect` (D-43).

## T19a — canal nativo
`uthmap/haptics` en `MainActivity.kt`, port inyectable `lib/core/haptics.dart` y **el permiso que
faltaba**: `android.permission.VIBRATE`. Sin él, `vibrate()` lanza `SecurityException` y el síntoma
habría sido idéntico al bug original.

Dos tropiezos propios, anotados para no repetirlos:
- El contrato pedía `AudioAttributes.USAGE_TOUCH`, que **no existe** en el SDK (fallo del Arquitecto).
  Se sustituyó por `USAGE_ASSISTANCE_SONIFICATION`, que es la que el sistema mapea a la categoría TOUCH.
- El primer build agotó los pasos del Operador; el arreglo fue de una línea.

## T19b — qué `usage` sobrevive en este teléfono
| `usage` | Resultado | Detalle |
|---|---|---|
| `touch` → `USAGE_ASSISTANCE_SONIFICATION` | `ignored_for_settings` (2/2) | El ajuste `TOUCH = OFF` del móvil lo silencia |
| `notification` → `USAGE_NOTIFICATION` | `finished` (2/2) | 78 ms y 51 ms |
| `alarm` → `USAGE_ALARM` | `finished` (2/2) | 45 ms y 45 ms |

Las entradas llegan como `effect` con `reason: null`, no como `performHapticFeedback(constant=N)`: el
canal nativo es el que dispara y no hubo caída al fallback. `TOUCH = OFF` e `IME = OFF` eran ajustes
reales del dispositivo, así que elegir `touch` "porque suena razonable" habría reintroducido el bug.

## T19c — cableado
- Llegada (Modo A): 2 pulsos `notification` de 40 ms separados 120 ms (D-37 intacta: ligero, sin sonido).
- Geocerca (Modo B): 1 pulso `alarm` de 120 ms.
- `SystemSound.play` retirado de `_alert()`: no-op en Android y sin rastro en el servicio.
- `NavigationController` acepta `Haptics haptics = const ChannelHaptics()`; las construcciones
  existentes no cambian.

Contradicción de la tarea que costó un reintento: dos tests previos afirmaban el mecanismo viejo
(`lightImpact` y `SystemSound`). Se reescribieron con fake del port y títulos honestos
("doble pulso notification de 40 ms", "geocerca emite un pulso alarm de 120 ms").

## Estado tras el bloque
`analyze` limpio, **137/137** (133 previos + 4 nuevos). `lib/` sin `SystemSound`.

## T19d — cierre extremo a extremo (2026-11-29)
`integration_test/arrival_probe_test.dart` instancia el `NavigationController` **sin inyectar `Haptics`** (canal
real), selecciona un edificio del catálogo incluido y inyecta un fix en su entrada. Test verde con marcas
`PROBE inicio/onArrival K/fin` sobre `9e9ad57` / `1.0.0+4`. El `dumpsys` posterior:

| Hora | Estado | Uso | Duración | `reason` |
|---|---|---|---|---|
| 16:08:31.720 | `finished` | `NOTIFICATION` | 83 ms | `null` |
| 16:08:31.810 | `finished` | `NOTIFICATION` | 46 ms | `null` |

Dos pulsos, sin ninguna entrada `performHapticFeedback`: el camino real de la app usa el canal nativo y no
cae al fallback. **T18 se cierra sin pisar el campus**; la percepción humana del aviso queda como punto de
G5b, no como deuda de código.

Cómo se desbloqueó el enlace (para no repetir la hora perdida): el puerto de *emparejamiento* y el de
*conexión* son distintos y el segundo cambia al tocar el interruptor; `adb mdns services` es la fuente de
verdad cuando el multicast funciona, y cuando no, la pantalla del teléfono justo antes de conectar.

## Límite conocido
Queda una copia vieja de la app en **Secure Folder** (usuario 150) que `adb` no puede borrar
(`SecurityException`); el `uninstall` del usuario 0 devolvió `DELETE_FAILED_INTERNAL_ERROR`. Conviene
eliminarla a mano desde el teléfono para que no ensucie futuros `dumpsys`.
