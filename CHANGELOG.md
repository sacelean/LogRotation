# Changelog

## Sin publicar

### 0.5.1 · Interfaz de entrenamiento

- Entrenar abre la última rotación y agrupa el inicio, los filtros y el paso inicial en **Opciones de práctica**.
- Rotaciones separa la importación del listado y permite renombrar y confirmar el borrado desde cada fila.
- Ajustes incluye deslizadores, casillas y vista previa. El minimapa permite abrir cada sección.
- `/logrot minimap` vuelve a crear el botón si faltaba, recupera su visibilidad y avisa si hay problemas con el minimapa o la textura.
- LogRotation se registra en LibDataBroker y LibDBIcon si están disponibles para que los agrupadores detecten el icono. El botón propio recupera su visibilidad tras `/reload` y conserva la posición del personaje.
- JEFE en dorado y ADD en azul aparecen en letras grandes, con el borde del icono a juego. El paso actual tiene un borde más grueso. El tiempo se muestra por separado.
- Una línea del color del nuevo objetivo anticipa los cambios directos entre JEFE y ADD. Al llegar al paso, un aviso de texto indica a qué objetivo cambiar.
- Durante la práctica, el menú **...** reúne reinicio y salida. Al terminar aparece el resumen con acceso al detalle de tiempos, errores y repetición. Historial permite volver a intentos anteriores.
- El TOC carga `Panels.lua` y declara 0.5.1. Se conservan las variables guardadas y el cálculo de las notas.
- Pruebas locales con `texlua` y simulación de la interfaz. Pendiente de validación dentro de WoW Retail.

### Evaluación e historial · Hito 0.5.0

- El informe incluye **Pasos**, **Errores** e **Historial**. Permite revisar la habilidad esperada, la ejecutada y el tiempo desde el inicio del intento, incluso si luego se corrige el error.
- La nota sobre 100 combina aciertos a la primera (60 %) y puntualidad (40 %). El informe muestra la mejor racha, los pasos evaluados y los que no se pudieron evaluar.
- Cada personaje conserva los últimos 10 intentos nuevos por rotación, modo y filtro. Los informes de la 0.4.2 se mantienen aparte. Se puede seleccionar y repetir un intento por fecha.
- En este hito se incorporaron `Evaluation.lua` y `Report.lua` con el TOC aún en 0.4.2. No se ha publicado una versión nueva.
- Han pasado con `texlua` las pruebas de [avisos](tests/display.lua), [minimapa](tests/minimap.lua), [evaluación](tests/evaluation.lua) e [integración del informe](tests/report_ui.lua). Quedan pendientes las [pruebas en WoW Retail](ROADMAP.md#050--evaluación-e-historial).

### Desarrollo y documentación

- Actualizado [AGENTS.md](AGENTS.md) con criterios para elegir modelo y razonamiento por subtarea, limitar la delegación a dos subagentes simultáneos por defecto y resumir qué agentes y modelos participaron.
- Añadido el [PNG original del muñeco de entrenamiento](assets/LogRotation.png). Se puede abrir desde el icono del README y queda fuera de la instalación de WoW.
- Añadidas las instrucciones comunes en [AGENTS.md](AGENTS.md), con criterios de delegación, pruebas, documentación, commits y publicación.
- Configurados siete perfiles personalizados de Codex en [.codex/agents](.codex/agents): arquitectura, desarrollo Lua, Blizzard API, rendimiento, UI/UX, QA y documentación/releases.
- Actualizados README y REQUISITOS para documentar el proceso de desarrollo.

Para el histórico funcional de versiones anteriores y las mejoras previstas, consulta [ROADMAP.md](ROADMAP.md) y [REQUISITOS.md](REQUISITOS.md).
