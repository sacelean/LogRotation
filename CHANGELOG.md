# Changelog

## Sin publicar

### Evaluación e historial · Hito 0.5.0 en desarrollo

- El informe incluye **Pasos**, **Errores** e **Historial**. Permite revisar la habilidad esperada, la ejecutada y el tiempo desde el inicio del intento, incluso si luego se corrige el error.
- La nota sobre 100 combina aciertos a la primera (60 %) y puntualidad (40 %). El informe muestra la mejor racha, los pasos evaluados y los que no se pudieron evaluar.
- Cada personaje conserva los últimos 10 intentos nuevos por rotación, modo y filtro. Los informes de la 0.4.2 se mantienen aparte. Se puede seleccionar y repetir un intento por fecha.
- El TOC carga `Evaluation.lua` y `Report.lua` y mantiene la versión 0.4.2. No se ha publicado una versión nueva.
- Han pasado con `texlua` las pruebas de [avisos](tests/display.lua), [minimapa](tests/minimap.lua), [evaluación](tests/evaluation.lua) e [integración del informe](tests/report_ui.lua). Quedan pendientes las [pruebas en WoW Retail](ROADMAP.md#050--evaluación-e-historial).

### Desarrollo y documentación

- Actualizado [AGENTS.md](AGENTS.md) con criterios para elegir modelo y razonamiento por subtarea, limitar la delegación a dos subagentes simultáneos por defecto y resumir qué agentes y modelos participaron.
- Añadido el [PNG original del muñeco de entrenamiento](assets/LogRotation.png). Se puede abrir desde el icono del README y queda fuera de la instalación de WoW.
- Añadidas las instrucciones comunes en [AGENTS.md](AGENTS.md), con criterios de delegación, pruebas, documentación, commits y publicación.
- Configurados siete perfiles personalizados de Codex en [.codex/agents](.codex/agents): arquitectura, desarrollo Lua, Blizzard API, rendimiento, UI/UX, QA y documentación/releases.
- Actualizados README y REQUISITOS para documentar el proceso de desarrollo.

Para el histórico funcional de versiones anteriores y las mejoras previstas, consulta [ROADMAP.md](ROADMAP.md) y [REQUISITOS.md](REQUISITOS.md).
