# Sesión 2026-11-28/29 — El bug de los avisos, cerrado de raíz

## De dónde veníamos
T18 estaba abierta desde el 24: en el SM-A065M la llegada no avisaba y la geocerca no sonaba. La
hipótesis dominante era hardware, pero el 27 se dejó un probe escrito sin verificar y el árbol sin
commitear. La primera hora de la sesión se fue en recuperar el terreno, no en escribir código.

## Cronología (cuatro puertas, seis commits)
| Puerta | Commits | Qué cerró |
|---|---|---|
| GC-3 | `51164b8` + `3b8e243` | Árbol verificado (analyze limpio, 128/128), `1.0.0+2` y docs de tres días sin commitear |
| GC-4 | `87b6523` + `b3fcd74` | Canal nativo `uthmap/haptics` + permiso `VIBRATE` + `1.0.0+3` |
| GC-5 | `4aa771b` + `9e9ad57` | Probe de `usage` en device y cableado de llegada/geocerca + `1.0.0+4` |
| GC-6 | `4a98ad0` + `85f0c9f` | Prueba extremo a extremo: la app real vibra |

## Lo que quedó probado, no supuesto
- Framework: 6/6 impactos (`lightImpact`→`constant=1`, `heavyImpact`→`constant=6`) salen
  `ignored_unsupported`; `HapticFeedback.vibrate()` y `SystemSound.alert` no dejan ni entrada.
- Canal nativo: `touch` = `ignored_for_settings` (el móvil tenía `TOUCH = OFF`), `notification` y
  `alarm` = `finished`.
- Camino real de la app (`NavigationController` sin inyectar `Haptics`, `1.0.0+4`, `versionCode=4`):
  dos pulsos `NOTIFICATION` (`finished`, 83 y 46 ms, `reason: null`), ninguna `performHapticFeedback`.

## Decisiones
- **D-46** · Commit partido en código/docs; el `.docx` fuera de git; build identificable (+N) en cada run.
- **D-47** · La evidencia de campo la escribe el Arquitecto; el Operador no puede escribir en `docs/`.
- **D-48** · Avisos por canal nativo `Vibrator`, sin dependencias nuevas.
- **D-49** · El `usage` se mide, no se adivina.
- **D-50** · La instrumentación de prueba puede correr sin commit propio si el diff se limita a
  `integration_test/` y `lib/`+`android/` están commiteados.
- **D-51** · Llegada = 2× `notification`/40 ms a 120 ms; geocerca = 1× `alarm`/120 ms; `SystemSound` fuera.

## Errores propios que costaron turnos (para no repetirlos)
1. El contrato de T19a pedía `AudioAttributes.USAGE_TOUCH`, que **no existe** en el SDK; la correcta es
   `USAGE_ASSISTANCE_SONIFICATION`. Fallo del Arquitecto, no del Operador.
2. T19c pedía a la vez "no toques tests existentes" y "elimina `SystemSound`", cuando dos tests
   afirmaban justo eso. Contradicción mía; se resolvió reescribiéndolos con fake del port.
3. La `guard` de procedencia obligó a dos bumps de versión intermedios (`+3`, `+4`); barato comparado
   con otro falso positivo tipo T15.

## Fricción externa que hay que tener presente
- **El enlace con el móvil es lo más caro de la sesión.** USB no aparece en el árbol (cable/puerto),
  y la depuración inalámbrica se rompió tres veces por: puerto de *emparejamiento* confundido con el
  de *conexión*, puerto que caduca al salir de la pantalla, y cambio de red del PC (`192.168.0.x` →
  `192.168.110.x`). Recetas que funcionaron: `adb mdns services` para leer el puerto real; si el
  multicast está bloqueado, mirar la pantalla justo antes de conectar; `adb disconnect` para limpiar
  entradas `offline`.
- **Copia fantasma en Secure Folder** (usuario 150): `adb uninstall` devuelve
  `DELETE_FAILED_INTERNAL_ERROR` y puede ensuciar futuros `dumpsys`. Borrarla a mano en el teléfono.
- El paquete desaparece del usuario 0 tras `flutter test integration_test`; por eso `versionCode` se
  verifica con `aapt2` sobre el APK, no con `dumpsys package`.

## Lo que queda
| Prioridad | Bloque | Requiere |
|---|---|---|
| P2 | G5b-lite: Modo A/B con GPS, offline, OSM, degradación de vídeo; percepción humana del aviso | Campus |
| P3 | G5σ + filtro α | Terminal con giroscopio |
| P4 | DOC-01: 6 placeholders, 4 capturas de §5.2, hoja "Nota para el equipo" | Escritorio |

Estado: **137/137**, analyze limpio, árbol limpio en `85f0c9f`.
