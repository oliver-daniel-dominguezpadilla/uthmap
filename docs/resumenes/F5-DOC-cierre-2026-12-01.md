# F5 · Bloque de cierre documental del 2026-12-01 (DOC-01b, T-DOC-02…04)

- **Fecha:** 2026-12-01
- **Fase/bloque:** F5 (documentación y entrega) + un arreglo de robustez en `lib/data/`
- **Objetivo:** dejar el entregable sin placeholders, el repositorio legible para la defensa y la suite
  verificada, sin tocar UI ni contrato público. El campo (G5b, G5σ) no se pudo ejecutar: `adb` sin
  dispositivo todo el día.

## Qué cambió (archivos)

| Archivo | Cambio |
|---|---|
| `docs/09-documentacion-proyecto-final.html` | 0 marcadores `[COMPLETAR]`: portada (3 integrantes con matrícula, profesor, repo público de GitHub, fecha 1-dic-2026), §1.2.1–1.2.4 con el reparto real, dominios por integrante; `128`/`137` → `139`; eliminada la hoja "Nota para el equipo" |
| `docs/10-livecoding.md` | **Nuevo.** 29 preguntas capciosas con respuesta y ancla en código, más 3 preguntas trampa y los 2 puntos de defensa rescatados de la hoja eliminada |
| `README.md` | Reescrito al estado real (8 secciones). El original afirmaba coordenadas ficticias, "prototipo frontend puro", clips locales y 20 pruebas |
| `docs/01-api-contract.md` | Contrato alineado con D-30 (sin backoff, reintento único acotado) + fila nueva para `200 con data: []` |
| `lib/data/models.dart`, `media_cache.dart`, `campus_api.dart`, `catalog_repository.dart` | Comentarios `///` en toda declaración pública; ningún cambio de lógica (+196/−7) |
| `lib/data/catalog_repository.dart` | Guardia: un catálogo mapeado sin edificios no se persiste y devuelve `offline` (D-52) |
| `test/catalog_repository_sync_test.dart` | 2 tests nuevos del payload vacío (137 → 139) |
| `docs/STATE.md` | Fase del día, filas T-DOC-02/03/04 + DOC-01b + DOC-02, puerta GC-7, D-52 y D-53 |

## Verificación real
- `flutter analyze` → `No issues found!` (tras cada tanda; última corrida con los 139 tests).
- `flutter test` → `02:36 +139: All tests passed!`.
- `dart format lib/data` → `0 changed`; formato también limpio en el archivo de tests.
- Los 2 tests nuevos **muerden**: neutralizando la guardia fallan con `Expected: offline, Actual: actualizado`.
- `git diff --numstat`: comentarios en 4 archivos de `lib/data/` + `40/2` en el repositorio (14 líneas funcionales) + `79/0` en el test.
- `adb devices -l` vacío y `adb mdns services` sin servicios en dos comprobaciones separadas: el bloque de campo no era posible.

## Decisiones
- **D-52:** un payload v2 sin edificios se trata como respuesta no válida (no persiste, no avanza el
  timestamp, `offline`). Motivo: protegía el invariante 4 ante una respuesta malformada, no cubierta por
  la regla de 429.
- **D-53:** `README.md` es de solo lectura para el Arquitecto; lo corrige el Operador con la línea exacta.
- El documento decía **GitLab** en tres sitios y el repositorio es **GitHub público**; se verificó abriendo
  la URL antes de escribirlo. La fecha de entrega pasa de 25-nov a 1-dic.

## Errores propios del bloque (para no repetirlos)
1. **Cuatro delegaciones agotaron `steps`** (T-DOC-02 ×1, T-DOC-03 ×1, T-DOC-02c ×1, más el corte de este
   turno). El patrón es siempre el mismo: el Operador investiga antes de escribir y se queda sin presupuesto
   para el entregable. Regla para la próxima: **hechos ya verificados en el prompt, escritura primero,
   verificación después**, y partir en tareas de dos archivos como máximo.
2. Al añadir filas a `STATE.md` dejé un turno sin la leyenda de estados y con una fila huérfana antes de
   `## Puertas`; se corrigió en el turno siguiente. Editar la tabla completa de una vez es más seguro que
   insertar por fragmentos.
3. El agente que reescribió el README llegó a mencionar un "sector textual N/NE/E" para los cuadrantes:
   era una invención, el código usa las cuatro frases del wireframe. Se revisó el archivo completo tras la
   entrega; el texto final no la contiene. **Regla:** todo dato numérico o de comportamiento se relee en el
   archivo final antes de darlo por bueno.

## Pendientes al cerrar
1. **4 capturas de §5.2** (directorio, ficha, mapa OSM, panel de sensores) y regeneración del `.docx` con
   Word COM + `LinkFormat.SavePictureWithDocument = $true`.
2. **GC-7:** ejecutada el 2026-12-01 en dos commits (código y docs) tras verificar `No issues found!` y
   `+139: All tests passed!`. Sin cambios en `android/`, `pubspec.yaml` ni `lib/ui/`, así que no requirió
   bump de `version`. Las anotaciones de cierre del tablero posteriores al commit quedan en un tercer
   commit de documentación.
3. **G5b y T07 en campus** con el protocolo de `docs/08`; **G5σ** declarada limitación por falta de
   terminal con giroscopio (D-36). G6 **no** se abre sin evidencia de campo.

## Para retomar
- `docs/STATE.md` (tablero, GC-7, D-52/D-53).
- `docs/08-verificacion-campo.md` §1–§5 (protocolo listo para ejecutar tal cual).
- `docs/10-livecoding.md` (defensa).
- `lib/data/catalog_repository.dart` → `syncRemote` (guardia) y `test/catalog_repository_sync_test.dart`.
