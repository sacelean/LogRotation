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

El coordinador resuelve directamente las tareas pequeñas, como corregir un texto o ajustar el tamaño de un icono. Delega en los perfiles de `.codex/agents/` solo cuando el trabajo independiente o una revisión especializada aporten valor. Si el cliente no admite esos perfiles, aplica las instrucciones pertinentes desde el hilo principal e indica la limitación.

### Selección dinámica de modelos

Elige para cada subtarea el modelo disponible de menor consumo que pueda resolverla con calidad. Respeta las preferencias explícitas del propietario y las capacidades del cliente. Usa esta tabla como guía al delegar, sin fijar modelos ni niveles de razonamiento en los TOML.

| Perfil | Encargo | Habitual | Complejo |
|---|---|---|---|
| Coordinador | Planificación, integración y entrega | Sol | Astra |
| `arquitectura` | Revisar contratos, diseño entre módulos y migraciones | Sol | Astra |
| `desarrollo_lua` | Implementar funcionalidad y corregir errores en Lua | Sol | Astra |
| `blizzard_api` | Revisar eventos, datos restringidos y compatibilidad en combate | Sol | Astra |
| `rendimiento` | Auditar CPU, memoria y refresco u optimizar el código asignado | Sol | Astra |
| `ui_ux` | Diseñar e implementar paneles, minimapa, avisos e informes | Sol | Sol |
| `qa_testing` | Comprobar requisitos, reproducir fallos y añadir pruebas | Sol | Astra |
| `documentacion_releases` | Mantener documentación y preparar versiones | Luna | Sol |

- Cuando el cliente permita elegir, usa Luna (`gpt-6-luna`) para tareas acotadas y repetitivas, Sol (`gpt-6.2-sol`) para el desarrollo habitual y Astra (`gpt-6.3-astra`) para problemas complejos que justifiquen el coste adicional.
- Ajusta el razonamiento al trabajo. Usa un nivel bajo o medio para tareas sencillas si el modelo lo admite. Auméntalo solo cuando sea necesario para analizar dependencias, casos límite o riesgos. Con Luna, parte de `high` si está disponible.
- Justifica cualquier escalado por un riesgo o bloqueo concreto, como una posible pérdida de datos al migrar perfiles, una regresión entre varios módulos o pruebas contradictorias. Escala solo la parte afectada y aprovecha la evidencia reunida.
- El coordinador conserva el modelo seleccionado en la sesión. Su fila es una recomendación para elegir sesión. Si el cliente no permite elegir el modelo de un subagente o falta el modelo sugerido, usa uno adecuado disponible o la configuración heredada. No abras otra sesión solo para cambiar de modelo.

### Consumo y delegación

- Mantén por defecto **como máximo dos subagentes simultáneos**, sin contar al coordinador. Si hacen falta más especialistas, organiza turnos y respeta los límites inferiores del cliente. Los subagentes no delegan a su vez.
- Define para cada encargo una pregunta, los archivos y símbolos relevantes y el resultado esperado. Comparte hallazgos y diffs concretos. Evita repetir búsquedas, leer archivos completos innecesariamente o duplicar análisis, salvo que se requiera una verificación independiente.
- Asigna un único escritor por archivo. Pide informes internos breves con hallazgos, cambios, pruebas y bloqueos. Incluye registros extensos solo si hacen falta para diagnosticar un fallo.
- Reutiliza resultados válidos de la misma revisión. Mantén todas las pruebas y controles de calidad aplicables al cambio integrado, aunque el coordinador trabaje solo.

### Flujo de trabajo

1. **Contexto.** Revisa la rama, el diff, los requisitos y el código implicado. Consulta al propietario antes de tomar decisiones importantes.
2. **Diseño e implementación.** Revisa la viabilidad y los riesgos. En cambios complejos, delega el análisis pertinente. Distribuye la implementación entre Lua e interfaz cuando se pueda separar.
3. **Revisión.** Verifica los requisitos, la compatibilidad y el rendimiento que afecte el cambio. Corrige regresiones y comunica los bloqueos.
4. **Documentación.** Actualiza los documentos pertinentes con los cambios integrados y los resultados de las pruebas.
5. **Entrega.** Solo el coordinador integra, comprueba el diff y las pruebas finales, realiza el commit y lo sube a GitHub. Comprueba los workflows antes del push. Si la rama está protegida o publicaría automáticamente en CurseForge, usa una rama o PR segura sin activar la publicación.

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

Informa al propietario de qué se cambió, qué se probó, qué queda pendiente, decisiones tomadas y enlace al commit o PR. Añade una línea con los agentes que intervinieron y los modelos utilizados cuando se puedan verificar. Si trabajaste sin subagentes, indícalo. Distingue el modelo solicitado del confirmado y evita estimar tokens o ahorros sin mediciones.
