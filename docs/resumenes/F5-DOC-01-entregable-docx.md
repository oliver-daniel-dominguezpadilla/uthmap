# F5-DOC-01 · Entregable de documentación del Proyecto Final (.docx)

- **Fecha:** 2026-11-25
- **Tarea/fase:** F5 (bloque de documentación y entrega, sin código de app) · DOC-01
- **Objetivo:** producir el documento funcional/técnico/de validación que exige la estructura del profesor (6 apartados) a partir del código real, en `.docx` editable para que el equipo lo corrija.

## Qué cambió (archivos)
- `docs/09-documentacion-proyecto-final.html` — **fuente única** del documento (688 líneas, 66 620 B): portada, §1–§6, Anexo A y una hoja final "Nota para el equipo".
- `docs/09-documentacion-proyecto-final.docx` — resultado convertido (742 272 B, 35 páginas, 8 571 palabras, 630 párrafos, 3 imágenes embebidas).
- Copia de entrega: `C:\Users\olive\Desktop\UTH\Desarrollo aplicaciones moviles\UthMap - Documentacion del Proyecto Final.docx`.
- `docs/STATE.md` — decisión D-42 y fila de tarea DOC-01.
- Nada de `lib/`, `test/`, `android/`, `pubspec.yaml`.

## Contenido (trazabilidad)
- §1 propósito, beneficios y cinco fuentes de partida (PDF del profesor, manual de endpoints, 4 wireframes, captura de campo, prototipo previo).
- §2 alcance real y tabla de exclusiones con motivo (video `null`, sonido Android, σ<5°, 2 edificios sin coordenadas, huella derivada, iOS/web, backend propio).
- §3 seis escenarios de reutilización + campos de backend que exigiría cada uno.
- §4 doce limitantes con evidencia y solución aplicada/recomendada.
- §5 mapa de navegación (5 bloques + 2 modales) y capturas reales de `docs/screenshots/`.
- §6 código **verbatim** del repo: `CatalogRepository`, `setRealSensors`/`_listenPosition`, `haversineM`, `initialBearingDeg`/`LowPassAngle`/`_ingestCompass`, `geofenceInside`/`_evaluateGeofence`, `OsmMapView`.

## Decisiones
- **D-42:** se descarta el pipeline `HTML → Word COM` para entregables formales (HTML importado = estilos directos, sin Título 1/índice/numeración; el resultado "se ve horrible" según el usuario). La próxima vez: skill de documentos, `python-docx` con estilos reales, o `pandoc` + `--reference-doc`. Requiere instalar herramienta antes.
- Contexto de herramienta en esta máquina: **sin `pandoc`, sin LibreOffice, sin `pdftotext`**; hay Python 3.12.10 (con `pypdf` 7.1.1) y Word 16 por COM.

## Verificación real
- Conversión: `Word.Documents.Open(html)` + `SaveAs2(...,16)` con `LinkFormat.SavePictureWithDocument = $true` (sin eso las capturas quedaban **vinculadas** y se perdían al mover el archivo).
- `ComputeStatistics`: `pages=35 words=8571 imgs=3`; sin diálogos, sin `WINWORD` residual.
- `python zipfile`: `word/media/image1..3.png` presentes, `testzip()` = None, 15 entradas; marcadores `brújula`, `Aplicación`, `Haversine`, `6.6. Uso e integración de mapas`, `Anexo A` presentes; sin mojibake (no hizo falta BOM).
- Copia a Escritorio: 742 272 B en destino, idéntico al origen.

## Pendientes
1. **Placeholders rojos** (`[COMPLETAR: …]`): portada (integrantes, profesor, URL de GitLab) y §1.2.1–1.2.4 (quién creó repo/proyecto, reparto de investigación, nº de máquinas, dominios para defensa en vivo).
2. **Cuatro capturas** en §5.2: directorio, ficha, mapa OSM y panel de sensores (marcadas con recuadro punteado).
3. Borrar la hoja "Nota para el equipo" antes de entregar.
4. **Decisión humana sobre git**: el `.docx` (742 KB binario) está dentro de `docs/` y se versionaría. Alternativas: añadir patrón a `.gitignore` (lo edita el humano) o dejar solo el `.html`.
5. Regenerar con herramienta dedicada antes de una entrega formal (D-42).

## Riesgos abiertos
- **R-doc-1:** calidad visual insuficiente por D-42; mitigado mientras se acepte el HTML como fuente y el `.docx` como borrador.
- **R-doc-2:** §1.2 y §5.2 dependen de información que solo el equipo tiene; si se entrega sin completar, el documento queda incoherente (es visible en rojo).
- **R-doc-3:** el `.docx` dentro de `docs/` infla el repositorio si se versiona.

## Para retomar
- `docs/STATE.md` — tablero y D-42 (obligatorio).
- `docs/09-documentacion-proyecto-final.html` — fuente editable; el `.docx` se regenera desde ahí (obligatorio si se retoma el documento).
- `docs/01-api-contract.md` y `docs/02-algoritmos.md` — solo si hay que ampliar §6 o §2.
- `docs/resumenes/F3-cierre-campo-2026-11-24.md` y `docs/08-verificacion-campo.md` — al retomar el trabajo de campo/backend (T18, G5).
