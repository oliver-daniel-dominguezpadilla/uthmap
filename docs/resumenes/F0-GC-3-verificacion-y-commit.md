# GC-3 — Verificación del árbol y commit doble (2026-11-28)

## Punto de partida
Tras la interrupción del 2026-11-27 el probe de hápticos (T18) estaba escrito pero sin verificar. La
verificación reveló algo mayor: **nada posterior a `f5e8f40` estaba commiteado**, incluido todo el
trabajo de documentación de las sesiones del 25 al 27.

## Verificación (host Windows, árbol previo al commit)
| Comprobación | Resultado |
|---|---|
| `flutter pub get` | Resuelve; 5 paquetes con versión mayor incompatible por constraints. Sin acción. |
| `flutter analyze` | `No issues found!` (246.9 s: arranque en frío del analysis server) |
| `flutter test` | **128/128** |
| Probe compila | Sí, y no altera la suite: vive en `integration_test/`, fuera de `test/` (por eso 128 y no 129) |
| `lib/` y `test/` | Ausentes de `git status` → el código verde sigue siendo el de `f5e8f40` |
| `pubspec.yaml` | Solo `integration_test` (SDK) añadido en `dev_dependencies`; ninguna dependencia de producción |

## T18-prep (operador, tarea atómica)
`version: 1.0.0+1` → `1.0.0+2`, único cambio. Motivo: con `+1` fijo el APK del probe no se distingue de
los builds anteriores, que es exactamente el falso positivo que costó T15. `analyze` limpio y 128/128
tras el cambio.

## Decisiones nuevas
- **D-46** · (a) commit partido en código y docs, para poder revertir el probe sin arrastrar la
  narrativa; (b) `docs/09-*.docx` fuera de git (742 KB de binario regenerable, diffs ilegibles), se
  versiona el `.html` fuente; (c) el probe se ejecuta sobre un build identificable (`1.0.0+2`).

## Commits (ejecutados por el humano, puerta GC-3)
| Commit | Contenido | Tamaño |
|---|---|---|
| `51164b8` | `test(t18)`: probe + `pubspec.yaml` + `pubspec.lock` + `.gitignore` (excluye el `.docx`) | 4 archivos, +92/−1 |
| `3b8e243` | `docs`: `STATE.md`, `07`, `08`, `resumenes/` (índice, T17 y 4 nuevos), `docs/09-*.html` | 10 archivos, +953/−29 |

Push `f5e8f40..3b8e243` a `main`; `git status --short` vacío.

## Lo que queda
P1 probe en SM-A065M (`dumpsys vibrator_manager` antes/después) → P2 G5b-lite → P3 G5σ con giroscopio
→ P4 remate DOC-01 (6 placeholders, 4 capturas, hoja "Nota para el equipo"). El `.docx` no entra en
git, así que su regeneración no ensucia el árbol.
