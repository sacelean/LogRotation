# Changelog

## Sin publicar

### 0.8.0 · Importador web en desarrollo

- Primer despliegue privado de LogRotation en ChatGPT Sites. Si falta alguna credencial de Warcraft Logs, la portada ofrece el ejemplo y explica por qué no se pueden abrir informes reales.
- Verificada la copia del LR1 de ejemplo en el navegador de vista previa. El Worker y la versión local generan el mismo LR1 anónimo en las pruebas simuladas.
- El servidor Node.js permite consultar informes públicos de Warcraft Logs sin que cada jugador inicie sesión. La conexión con un informe real está pendiente de validación.
- El prepull descarta los lanzamientos del grupo de enemigos anterior y conserva el segundo cero cuando dos combates son consecutivos.
- Demostración sin conexión con selección de combate, jugador, especialización, intervalo y prepull.
- Revisión de objetivos, lanzamientos simultáneos, posibles duplicados y efectos automáticos. Permite quitar pasos y clasificar habilidades.
- Los códigos LR1 omiten nombres e identificadores de informe, combate y jugador. Puedes abrir el combate original desde la revisión. El addon 0.7.0 sigue leyendo los códigos anteriores.

### 0.7.0 · Atajos y filtros avanzados

- En **Entrenar → Opciones de práctica → Filtros avanzados** puedes buscar una habilidad por nombre o ID, incluirla o excluirla y ver cuántos pasos quedan.
- Clasifica manualmente defensivos, interrupciones, pociones y abalorios por rotación. Excluir una categoría conserva los tiempos de los demás pasos. Puedes incluir excepciones individuales.
- El historial conserva diez intentos por selección, filtro básico, modo y rotación. **Selecciones previas** recupera los pasos de un historial anterior. **Restaurar todos los pasos** mantiene las categorías.

- Las tarjetas detectan teclas y botones del ratón en las barras de Blizzard, ElvUI, Bartender4 y Dominos.
- Se reconocen macros sencillas de un solo hechizo. Las macros ambiguas se omiten y se prioriza el botón directo.
- Los cambios de teclas, macros, página o forma actualizan la vista previa fuera de combate. Durante el combate se usa la última lectura completada.

### Cuenta de banda · en desarrollo

- Activa **Ajustes → Seguir la cuenta atrás de banda** junto con el inicio automático para practicar el prepull con la cuenta nativa de WoW. La opción viene desactivada.
- La práctica sigue el cero de la cuenta, excluye los pasos ya pasados y conserva el progreso al entrar en combate. Cancelar una espera vacía no añade un intento.
- El historial identifica los inicios de **Banda** y permite repetirlos localmente. Las prácticas manuales y las grabaciones tienen prioridad.

### Recuperación de la posición · en desarrollo

- Preparado el motor de recuperación para **Híbrido** y **Secuencial**. La opción sigue desactivada hasta completar el selector de práctica. El inicio automático en combate y la cuenta de banda quedan fuera de la recuperación.
- El resumen muestra las recuperaciones y **Ver tiempos** marca la habilidad donde retomaste la secuencia. Los pasos sin ejecutar quedan separados de los saltos manuales y de los datos ocultos por WoW.

### 0.6.3 · Ritmo, pausa y reinicio por error

- En **Entrenar → Opciones de práctica → Ritmo y errores** puedes practicar al 50 %, 75 %, 90 %, 100 % o 125 %. El historial muestra el ritmo y compara intentos a la misma velocidad.
- **Pausar** y **Reanudar** conservan el paso y el tiempo restante, incluso durante la cuenta atrás.
- Activa **Reiniciar al equivocarme** para guardar el parcial y repetir la preparación solo si lanzas una habilidad incorrecta. El inicio automático en combate sigue al 100 %, sin pausa ni reinicio por error.
- Corregida una omisión en modo cronológico cuando dos pasos coinciden y el primero se confirma exactamente 250 ms tarde.

### 0.6.2 · Entrenamiento por tramos y bucles

- En **Entrenar → Opciones de práctica → Tramo de práctica** puedes elegir los primeros 30, 60 o 90 segundos con prepull o indicar un intervalo personalizado.
- Activa **Repetir en bucle** en el muñeco para repetir el tramo con la preparación elegida en cada vuelta. Pulsa **Terminar** para parar.
- Cada vuelta tiene su propio resultado. El historial identifica el tramo y permite repetirlo o compararlo con otros intentos compatibles.

### 0.6.1 · Compartir rotaciones

- Abre **Rotaciones → ... → Exportar** para revisar y copiar un código LR1 de una grabación o de una rotación importada.
- La copia conserva todos los pasos y excluye siempre los identificadores de Warcraft Logs, el nombre local, el historial, los atajos y los ajustes.
- El receptor puede practicar con sus propias teclas. Volver a importar el mismo código compartido conserva sus intentos.

### 0.6.0 · Grabación de openers

- Graba tu apertura con un muñeco desde **Rotaciones** o desde **Entrenar** si todavía no has importado nada.
- Revisa las habilidades confirmadas y sus intervalos. Si faltan confirmaciones o WoW oculta datos, verás un aviso.
- Guarda la secuencia como una rotación independiente y compara tus intentos en los tres modos. Si cierras el panel antes de guardar, puedes recuperar los pasos hasta recargar la interfaz.

### 0.5.2 · Preparación del jugador

- Al pulsar **Empezar práctica** con un muñeco seleccionado, verás **3, 2, 1** en privado. La preparación queda fuera de la puntuación y se omite en jefes e inicios automáticos.
- En **Opciones de práctica → Inicio** puedes empezar al instante o elegir un prepull de 3, 5 o 10 segundos para medir también el primer lanzamiento. Solo aparece una cuenta.
- Cancelar la preparación, cambiar de objetivo o entrar en un encuentro durante la espera deja el historial intacto.

## Versiones anteriores

### 0.5.1 · Interfaz de entrenamiento

- Entrenar abre la última rotación y agrupa el inicio, los filtros y el paso inicial en **Opciones de práctica**.
- Rotaciones separa la importación del listado y permite renombrar y confirmar el borrado desde cada fila.
- Ajustes incluye deslizadores, casillas y vista previa. El minimapa permite abrir cada sección.
- Se recupera el botón nativo de la 0.4.1 con el icono personalizado y el menú actual. Se retiran el registro en LibDataBroker y LibDBIcon y la comprobación temporizada. Si un agrupador ya ha movido el botón a su barra, se respeta su anclaje.
- `/logrot minimap` conserva la recuperación manual del botón independiente. La causa del fallo tras `/reload` sigue pendiente de confirmación en WoW.
- JEFE en dorado y ADD en azul aparecen en letras grandes, con el borde del icono a juego. El paso actual tiene un borde más grueso. El tiempo se muestra por separado.
- Una línea del color del nuevo objetivo anticipa los cambios directos entre JEFE y ADD. Al llegar al paso, un aviso de texto indica a qué objetivo cambiar.
- El test manual en un muñeco reconocido muestra la cuenta atrás elegida en números grandes. El aviso es privado, se sincroniza con el prepull y se omite en jefes e inicios automáticos.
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

- Añadidos scripts de empaquetado y publicación en CurseForge (proyecto 1909765), con comprobación local y preflight sin subida.

- Actualizado [AGENTS.md](AGENTS.md) con criterios para elegir modelo y razonamiento por subtarea, limitar la delegación a dos subagentes simultáneos por defecto y resumir qué agentes y modelos participaron.
- Añadido el [PNG original del muñeco de entrenamiento](assets/LogRotation.png). Se puede abrir desde el icono del README y queda fuera de la instalación de WoW.
- Añadidas las instrucciones comunes en [AGENTS.md](AGENTS.md), con criterios de delegación, pruebas, documentación, commits y publicación.
- Configurados siete perfiles personalizados de Codex en [.codex/agents](.codex/agents): arquitectura, desarrollo Lua, Blizzard API, rendimiento, UI/UX, QA y documentación/releases.
- Actualizados README y REQUISITOS para documentar el proceso de desarrollo.

Para el histórico funcional de versiones anteriores y las mejoras previstas, consulta [ROADMAP.md](ROADMAP.md) y [REQUISITOS.md](REQUISITOS.md).
