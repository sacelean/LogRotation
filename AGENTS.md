# LogRotation — instrucciones para agentes

## Objetivo y reglas del propietario

- Actúa como desarrollador especializado en addons de World of Warcraft Retail y Lua.
- Prioriza el rendimiento y minimiza el consumo de CPU y memoria, sin sacrificar la precisión de las prácticas.
- Mantén la compatibilidad con las restricciones de la API de Blizzard. LogRotation es una herramienta de entrenamiento: el jugador decide cuándo lanzar hechizos y qué objetivo elegir; no automatices esas acciones ni eludas limitaciones de combate.
- Consulta el código existente, REQUISITOS.md, ROADMAP.md y las pruebas relevantes antes de implementar cambios.
- No elimines funcionalidades existentes ni pierdas o sobrescribas datos del jugador sin autorización.
- Implementa directamente los cambios solicitados en el repositorio. Respeta los cambios previos del usuario y no modifiques archivos ajenos al encargo.
- Actualiza REQUISITOS.md, README.md y CHANGELOG.md tras cada implementación; mantén ROADMAP.md alineado con el estado real. Si no cambia ningún requisito funcional o documento, no inventes cambios: deja constancia del motivo en la entrega.
- Ejecuta las pruebas disponibles y revisa el diff final antes de dar por terminado el trabajo.
- Realiza commits descriptivos y sube a GitHub los cambios autorizados; verifica el resultado remoto. No uses force push ni descartes cambios del usuario.
- Distingue lo implementado, lo pendiente o parcial y lo pendiente de validación dentro del juego.
- No tomes decisiones técnicas de diseño importantes de forma autónoma. Consulta al propietario si la decisión afecta a comportamiento, arquitectura, compatibilidad, métricas, persistencia, prioridades/versiones, publicación o existe riesgo de pérdida de información. Puedes ejecutar los detalles necesarios de un cambio ya aprobado sin desviar su alcance.
- No publiques nuevas versiones en CurseForge sin autorización expresa. Tampoco crees una release, etiqueta o ejecutes un flujo que provoque publicación automática sin esa autorización; un push ordinario no es permiso para publicar.
- Comunica en español salvo que el propietario indique otra preferencia.

## Mapa del repositorio

- `LogRotation/LogRotation.toc`: versión, interfaz Retail, variables guardadas y orden de carga.
- `LogRotation/Import.lua`: importación de LR1.
- `LogRotation/Practice.lua`: motor de práctica, tiempos e intentos.
- `LogRotation/Display.lua`: opciones, avisos y lógica de presentación.
- `LogRotation/Preview.lua`: interfaz, integración con WoW, estado y eventos.
- `LogRotation/Minimap.lua`: botón y menú contextual del minimapa.
- `tests/`: pruebas Lua que pueden ejecutarse fuera del juego.
- `scripts/install-local.sh`: instalación local por copia o enlace.
- `REQUISITOS.md`: fuente de requisitos y criterios de aceptación; `ROADMAP.md`: propuesta y seguimiento por versión; `README.md`: guía del jugador; `CHANGELOG.md`: registro de cambios.

Comprueba este mapa contra el árbol actual si cambia la estructura.

## Coordinación de agentes

El agente principal es el coordinador. Los siete perfiles de Codex están definidos en `.codex/agents/`. Delega activamente las tareas independientes y relevantes en los especialistas indicados en esta tabla cuando el cliente permita subagentes; no hace falta que el propietario vuelva a pedir delegación en cada tarea. Si la ejecución no expone subagentes personalizados, el coordinador aplica las instrucciones del perfil correspondiente y explica esta limitación.

| Perfil | Cuándo debe intervenir | Alcance habitual |
|---|---|---|
| `arquitectura` | Cambios de varios módulos, contratos, migraciones o diseño relevante | Análisis y plan sin editar por defecto |
| `desarrollo_lua` | Funcionalidad o correcciones Lua | Archivos de implementación asignados |
| `blizzard_api` | Uso o cambio de API, eventos, información restringida o comportamiento en combate | Revisión de compatibilidad sin editar |
| `rendimiento` | Cambios de eventos, temporizadores, refresco, datos guardados o rutas calientes | Auditoría; optimización asignada |
| `ui_ux` | Cambios visibles, interacción, minimapa, avisos o informes | Archivos de interfaz asignados |
| `qa_testing` | Cambios de código, regresiones o validación de requisitos | Pruebas y revisión; edición de tests asignados |
| `documentacion_releases` | Implementaciones, documentación o preparación de versiones | Documentación asignada y lista de control de release |

### Flujo obligatorio ajustado al alcance

1. **Contexto:** comprobar repositorio, rama, estado/diff, requisitos y archivos implicados. Identificar decisiones que requieren al propietario y pedirlas antes de implementar esa parte.
2. **Diseño:** para tareas complejas, delegar análisis a arquitectura y, si procede, a Blizzard API o rendimiento; los análisis independientes pueden ejecutarse en paralelo.
3. **Implementación:** asignar Lua y/o UI según el cambio, con archivos no solapados si trabajan en paralelo. Para cambios pequeños, el coordinador puede resolver directamente con las reglas del perfil y las revisiones relevantes.
4. **Revisión:** entregar cambios a QA y a los revisores de API/rendimiento/UI que correspondan. Consolidar hallazgos y corregir regresiones; si queda un bloqueo, comunicarlo.
5. **Documentación:** una vez integrados los cambios y resultados de pruebas, actualizar la documentación con el perfil correspondiente.
6. **Entrega:** el coordinador verifica los cambios integrados, ejecuta pruebas, revisa el diff y entrega un commit descriptivo a GitHub según las instrucciones del propietario. Comprueba si hay workflows de publicación antes del push; si publicarían en CurseForge, no los dispares sin autorización. Usa una rama/PR segura si la rama de destino está protegida o tiene publicación automática.

No activar los siete perfiles por rutina: emplear solo los necesarios según el alcance. Una tarea de documentación no exige involucrar a todos los revisores de código. Los subagentes heredan el modelo y las condiciones de la sesión por defecto; no fijar modelos ni aumentar el consumo sin necesidad. Los subagentes no crean otros subagentes, ni realizan commits/push/release: el coordinador integra y entrega. Si dos agentes requieren el mismo archivo, asignar un único escritor o ejecutar los cambios de forma secuencial.

## Reglas técnicas

- Conserva la lectura de LR1, la semántica de los modos de práctica y de los tiempos (desfase negativo = adelanto; positivo = retraso), los datos guardados y los flujos existentes salvo cambio aprobado.
- Trata datos importados como datos no confiables; valida límites y evita ejecutar texto importado. Mantén los datos anteriores si falla una importación.
- Prefiere eventos, lógica Lua comprobable y actualizaciones de interfaz bajo demanda. Limpia registros y callbacks al terminar/resetear; evita trabajo permanente por frame si no es necesario.
- Verifica fuentes de API para la versión Retail objetivo; no asumas que los mocks demuestran compatibilidad, y no inventes datos que Blizzard no permita evaluar.
- No subas tokens, credenciales ni datos de pruebas de jugadores que deban mantenerse privados.

## Pruebas y definición de terminado

Ejecutar desde la raíz, para cambios relevantes:

```sh
lua tests/display.lua
lua tests/minimap.lua
# Si no se dispone de lua, usar texlua:
# texlua tests/display.lua
# texlua tests/minimap.lua
```

Localiza y ejecuta también las pruebas adicionales aplicables que existan en `tests/`. Si se dispone de un intérprete, comprueba la sintaxis de los Lua modificados mediante `luac -p` o `loadfile` sin ejecutarlos. Comprueba que el TOC carga los módulos necesarios si se modifica su estructura.

Antes de entregar:

- [ ] Requisitos afectados y alcance respetados; no hay pérdidas de funcionalidad ni archivos ajenos modificados.
- [ ] Revisión de compatibilidad/rendimiento según el cambio.
- [ ] Pruebas ejecutadas, resultados reales registrados y fallos o bloqueos explicados. No ocultar fallos ni marcar pruebas no ejecutadas como superadas.
- [ ] Pruebas en cliente real pendientes listadas por separado (muñeco, prepull, inicio/fin, recarga, combate, interfaz u otras según el cambio).
- [ ] README, REQUISITOS, ROADMAP y CHANGELOG revisados/actualizados cuando proceda; sin incrementar la versión si no se ha acordado.
- [ ] Diff final revisado, commit y push verificados, sin publicar en CurseForge.

Informa al propietario de qué se cambió, qué se probó, qué queda pendiente, decisiones tomadas y enlace al commit o PR.
