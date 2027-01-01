# LogRotation · Requisitos funcionales y criterios de aceptación

[Inicio](README.md) · [Hoja de ruta](ROADMAP.md)

**Referencia funcional** · LogRotation 0.7.0 para WoW Retail, versión de desarrollo con filtros avanzados, atajos y cuenta de banda, pendiente de validación en el juego y sin publicar.

## Propósito y alcance

LogRotation permite practicar la secuencia de un jugador de referencia y responder a tres preguntas. ¿Qué habilidad toca? ¿Cuánto me adelanto o me retraso? ¿En qué pasos he mejorado desde el intento anterior?

El jugador controla sus hechizos y objetivos. El addon reproduce una secuencia importada o grabada en el muñeco. La rotación de referencia puede depender de talentos, recursos, fases y objetivos que no estén disponibles durante la práctica.

| Estado | Significado |
|---|---|
| Implementado | El comportamiento existe en el código de la versión de referencia. |
| Parcial | Existe una función básica y se especifica la ampliación prevista. |
| Propuesto | El comportamiento se ha definido para una versión futura. |

Cada apartado distingue el comportamiento actual del previsto. Los criterios de aceptación describen cómo verificar el requisito completo. Las pruebas locales se indican por separado de la validación en WoW.

## RF-01

### Importación de una secuencia LR1

**Implementado · 0.3.0.** Fuera de combate, el jugador pega un código y puede darle un nombre. La cabecera identifica la especialización y el número de pasos. Los códigos antiguos de Warcraft Logs pueden incluir informe, combate y jugador. El importador web y las copias compartidas usan los marcadores de [RF-14](#rf-14). Cada paso guarda tiempo del evento, ID de hechizo, duración registrada, tipo de objetivo y grupo.

El importador acepta hasta 3.000 pasos y 65.536 caracteres. Admite tiempos negativos y conserva el orden de eventos simultáneos. El código se interpreta como datos. Los atajos pertenecen al personaje local.

**Aceptación**

- [ ] Un código válido muestra la secuencia completa y conserva los pasos con la misma marca temporal.
- [ ] Una versión desconocida, una cantidad incoherente, un ID inválido o tiempos desordenados producen un error legible y conservan la rotación anterior.
- [ ] La rotación guardada vuelve a estar disponible al recargar la interfaz.

## RF-02

### Rotaciones guardadas y perfiles

**Parcial · 0.3.0 → 0.9.0.** La lista paginada de **Rotaciones** permite elegir entre las secuencias del personaje. El menú de cada fila permite exportar, renombrar o borrar con confirmación. Renombrar conserva los intentos y borrar una rotación distinta a la activa mantiene la selección. Cada una conserva su modo y filtro. Al reimportar el mismo código con otro nombre, se actualiza el nombre del perfil importado. Las grabaciones propias se conservan aparte. El inicio automático comprueba si la especialización coincide con la rotación seleccionada.

**Ampliación.** Asociar una rotación a una especialización y un encuentro. Seleccionar el perfil al detectar ambos datos. Si hay varias coincidencias, permitir elegir una predeterminada. Si no se identifica el encuentro, conservar la selección manual.

**Aceptación**

- [ ] Cambiar de personaje o rotación mantiene separados los ajustes y resultados.
- [ ] Dos encuentros de la misma especialización pueden utilizar rotaciones distintas.
- [ ] Un perfil incompatible no arranca automáticamente y el jugador puede cambiarlo.

## RF-03

### Interfaz de práctica y personalización

**Implementado · 0.5.1.** La ventana principal separa **Entrenar**, **Rotaciones**, **Historial** y **Ajustes**. Cada vista se crea en su primer uso y se reutiliza. Sin rotaciones, Entrenar ofrece importar un código LR1 fuera de combate. La importación usa una pantalla independiente y recupera el borrador en memoria si la interrumpe el combate.

Con una rotación seleccionada, Entrenar ofrece una vista previa, un selector de modo con explicación y **Empezar práctica**. **Opciones de práctica** agrupa el inicio, el filtro, el paso, el tramo y el ritmo. Durante el intento se muestran **Saltar**, **Terminar** y el menú **...** para reiniciar o salir. La práctica manual añade **Pausar** o **Reanudar**.

Por defecto, el panel móvil presenta la habilidad actual con un icono mayor y las dos siguientes. Muestra nombre, atajo disponible, tiempo de referencia y tipo de objetivo. En combate se utiliza la vista compacta de práctica.

En Entrenar, en la vista previa de Ajustes y durante la práctica, cada habilidad muestra el objetivo del paso LR1 separado del tiempo. **JEFE** (B) usa una etiqueta grande y un borde dorados. **ADD** (A) usa los mismos elementos en azul. El paso actual conserva el icono más grande y tiene el borde más grueso. Aliado (F) y Propio (S) se muestran en tono neutro. Un paso sin objetivo conocido (X) deja la etiqueta vacía. La indicación es informativa y no interviene en la puntuación.

Los cambios directos JEFE → ADD y ADD → JEFE entre pasos consecutivos de la secuencia filtrada se marcan con una línea del color del nuevo objetivo. La línea separa columnas o filas según la orientación. Al llegar al paso durante la práctica se muestra **CAMBIA AL ADD** o **CAMBIA AL JEFE**, incluso con un solo icono. El aviso desaparece al registrar el paso o avanzar. Se excluyen el primer paso del intento y las transiciones con Aliado, Propio o un objetivo desconocido. LR1 no distingue dos adds individuales.

**Ajustes** utiliza deslizadores y casillas con vista previa. Ofrece cinco tamaños de icono principal (36, 48, 60, 72 y 84 px), cinco niveles de opacidad (40, 55, 70, 85 y 100 %), orientación horizontal o vertical y entre una y cinco habilidades. La vista previa se actualiza al cambiar cada ajuste. La posición se guarda por personaje, relativa a la pantalla. `/logrot center` la centra. Restaurar el diseño conserva los sonidos y las rotaciones.

**Aceptación**

- [ ] La habilidad actual destaca, los atajos son legibles y al final de la secuencia se vacían los espacios sobrantes.
- [ ] Alternar JEFE y ADD con el mismo hechizo. Comprobar en WoW la legibilidad de etiquetas, bordes y atajos en ambas orientaciones, con uno y cinco iconos y con los tamaños mínimo y máximo.
- [ ] Verificar en WoW ambos sentidos del cambio, el aviso con un único icono y su ausencia al empezar en un paso intermedio o intercalar una habilidad propia.
- [ ] Los cambios de aspecto se ven en la vista previa y persisten tras recargar la interfaz.
- [ ] El jugador puede recuperar el panel si cambia la resolución o la escala de la interfaz.

## RF-04

### Atajos de teclado y ratón

**Implementado · 0.7.0.** El panel lee la casilla activa y la asignación efectiva de cada botón de Blizzard, ElvUI, Bartender4 y Dominos. Prioriza el hechizo directo, conserva las variantes de hechizo y muestra la primera tecla o botón del ratón válido. Las redirecciones a otros botones quedan excluidas.

Una macro debe tener un único lanzamiento identificable por nombre, con `/cast` o `/lanzar`. Admite `#showtooltip`, `#show` y condiciones de objetivo con alternativa `[]` para el mismo hechizo. Si WoW proporciona el ID del hechizo de la macro, el nombre de la macro debe ser único entre cuenta y personaje y el lanzamiento debe coincidir con ese ID. Se omiten secuencias, varios comandos de acción, objetos, alternativas separadas por punto y coma y datos restringidos. El addon no ejecuta ni guarda el texto de las macros.

Los eventos de teclas, macros, casilla, página, forma y hechizos se agrupan durante 150 ms. El índice temporal se construye una vez por refresco, fuera de combate. Cada habilidad distinta se resuelve una vez. Si el combate empieza durante la espera, se mantiene la última lectura completa hasta salir de combate.

**Aceptación local** · [Pruebas de atajos](tests/bindings.lua) y [panel con eventos simulados](tests/report_ui.lua).

- [x] Detectar hechizo directo, macro sencilla y habilidad sin tecla en los cuatro proveedores simulados.
- [x] Aislar proveedores ausentes, botones restringidos, nombres duplicados y macros ambiguas.
- [x] Cambiar la tecla y la página, agrupar eventos y mantener la última lectura en combate sin consultar las barras.

**Pendiente de validación en WoW** · Repetir con cada proveedor por separado. Asignar un atajo de teclado y otro de ratón, cambiar la página o forma, editar una macro de personaje, entrar en combate en el muñeco y recargar la interfaz. Verificar los atajos de la vista previa y de la práctica.

## RF-05

### Modos de reproducción y recuperación de la posición

**Parcial · recuperación en desarrollo.** El jugador selecciona cómo avanza la secuencia. La recuperación ya se puede probar en el motor. Falta cerrar el criterio de búsqueda y su relación con el reinicio antes de habilitarla en la interfaz.

| Modo | Qué mueve la cola | Comportamiento ante un paso pendiente |
|---|---|---|
| Secuencial | El lanzamiento correcto, un salto manual o la recuperación opcional | Espera al jugador. |
| Cronológico | El reloj de la secuencia | Al vencer la ventana sin acierto, registra una omisión o marca el paso como [sin evaluar](#rf-09) si WoW ocultó un lanzamiento. |
| Híbrido | El lanzamiento correcto, un salto manual o la recuperación opcional | Espera al jugador y muestra la diferencia con el tiempo de referencia. |

**Recuperación opcional en pruebas.** Solo en la práctica manual de Híbrido y Secuencial. El paso actual tiene prioridad. La búsqueda se limita a la secuencia filtrada y termina en el último paso del tramo o vuelta. El modo Cronológico y ambos inicios automáticos (combate y cuenta de banda) conservan su avance habitual. La recuperación exige un identificador de lanzamiento visible para poder descartar éxitos duplicados. Si WoW lo oculta, se conserva la comprobación normal del paso actual.

**Evaluación.** Cada paso sin ejecutar hasta la coincidencia se registra como omisión, salvo el paso pendiente si WoW ocultó el lanzamiento, que queda sin evaluar. El paso recuperado cuenta como acierto. Se mantiene la referencia temporal, incluida la velocidad. Si aún no hay reloj, el primer acierto lo sincroniza. Se conserva el historial sin modificar la rotación.

**Aceptación**

- [ ] Lanzar una habilidad distinta en secuencial o híbrido mantiene el paso actual con el reinicio por error y la recuperación automática desactivados.
- [ ] En cronológico la secuencia avanza sin pulsaciones. Dos hechizos simultáneos pueden registrarse sin duplicar un mismo lanzamiento.
- [ ] La resincronización identifica el nuevo paso, conserva el historial y distingue los pasos omitidos de los aciertos.

**Pruebas locales** · [Recuperación](tests/resync.lua) comprueba las coincidencias repetidas, la selección filtrada, el historial y ambos inicios automáticos. Pendiente de validación en WoW cuando esté disponible el selector.

## RF-06

### Inicio, prepull y fin de combate

**Implementado en desarrollo · serie 0.6.** La práctica puede iniciarse manualmente en un muñeco o automáticamente al entrar en combate con la especialización correspondiente. Se puede saltar un paso, reiniciar o terminar. El jugador puede iniciar una cuenta atrás local de 3, 5 o 10 segundos. Si la referencia empieza antes, la cuenta se amplía para incluir el prepull.

**Implementado · 0.5.1.** En el test manual con cuenta atrás y un muñeco seleccionado, mostrar sobre el panel los segundos restantes hasta el cero del intento. Se respeta la selección de 3, 5 o 10 segundos y el prepull negativo. El aviso solo es visible para el jugador. El addon reconoce al muñeco por el ID de criatura de un GUID accesible, independientemente de que el paso LR1 indique JEFE o ADD. Si el ID no está registrado, la identidad está restringida, hay un encuentro en curso o el inicio es automático, se omite el aviso grande. Al cambiar de objetivo o empezar un encuentro se retira el aviso sin interrumpir la práctica.

**Implementado · 0.5.2.** Al pulsar **Empezar práctica** con un muñeco reconocido, la opción predeterminada **Preparación (3 s)** muestra 3, 2 y 1 antes de evaluar. Durante la espera se ignoran lanzamientos, eventos ocultos y saltos. El modo cronológico comienza en el paso elegido al terminar la cuenta. Los otros modos conservan la sincronización con el primer acierto. Terminar, cerrar, cambiar de objetivo o iniciar un encuentro durante la preparación cancela la espera sin guardar un intento.

**Sin cuenta atrás** y el prepull medido de 3, 5 o 10 segundos sustituyen la preparación. El inicio automático, los comandos y el menú del minimapa conservan su comportamiento. La preparación no requiere nuevos datos guardados.

**Cuenta de banda · rama de desarrollo.** En Ajustes, **Seguir la cuenta atrás de banda** es opcional, por personaje y requiere el inicio automático. Solo se escuchan los eventos con ambas opciones activas. Se necesita estar en banda, fuera de combate y de un encuentro, con una rotación de la especialización activa que tenga pasos tras filtrar. Se preservan las prácticas manuales, las grabaciones y los borradores LR1.

El [gestor de temporizadores de Retail 12.1.7, compilación 71586](https://github.com/Gethe/wow-ui-source/blob/1b7e7107d1f403ecbffa334516e711861f8eb15e/Interface/AddOns/Blizzard_FrameXML/Timer.lua#L191-L202) recibe en el segundo argumento de `START_PLAYER_COUNTDOWN` los segundos restantes. Se ignoran nombres e identificadores del iniciador. Se usa el cero comunicado sin ampliarlo y se empieza en el primer paso cuyo éxito todavía sea posible. Se mantiene la rotación filtrada al 100 %, sin tramo, pausa, bucle, reinicio por error ni números grandes locales. Si falta un tiempo legible se espera al combate normal.

`CANCEL_PLAYER_COUNTDOWN` y `STOP_TIMER_OF_TYPE` de tipo `PlayerCountdown` interrumpen únicamente la cuenta pendiente. Al sustituirla se calcula otro cero. Un evento de cancelación retrasado no puede interrumpir una nueva cuenta o el encuentro que ya ha empezado. Se conserva la actividad previa y se descartan las esperas que solo registraron omisiones por reloj. Sin combate ni encuentro, la espera termina un segundo después del cero. El inicio de combate conserva los lanzamientos de prepull y su referencia. El historial distingue **Banda** de **Combate** y **Prepull**. Repetir desde el informe inicia una cuenta manual local.

**Aceptación**

- [ ] En WoW, probar 3, 5 y 10 segundos con muñeco, incluida una rotación con prepull negativo. Comprobar el cero, la cancelación, la ausencia de mensajes al grupo y que no aparece el aviso grande en jefes o inicios automáticos.
- [x] En simulación, comprobar los tres modos, el límite de inicio, la cancelación, el historial y la ausencia de cuentas consecutivas.
- [ ] En WoW, comprobar el 3, 2 y 1 predeterminado en el muñeco, lanzar antes y después del cero y verificar que cancelar la preparación deja intacto el historial.
- [ ] Entrar en combate mantiene visible el panel y respeta un test ya iniciado.
- [ ] El inicio automático reconoce una sola vez el lanzamiento que abre el combate. Al iniciar otro pull, la secuencia vuelve al principio aplicable.
- [x] En simulación, probar prepull negativo, sustitución y cancelación, segundos ocultos, desfase en tres modos, ausencia de duplicados y de intentos vacíos, borradores y grabación.
- [ ] En WoW, validar con una cuenta nativa de banda los segundos recibidos, la cancelación, el reinicio, un pull anticipado, el fin de combate y una recarga. Comprobar el comportamiento de los addons de banda que usen esa cuenta.

## RF-07

### Filtros de habilidades

**Implementado · 0.7.0.** Se mantienen las cuatro vistas básicas por rotación. Rotación principal incluye R, Con utilidades añade U, Con objetos añade I y Todo incluye R, U e I. El editor avanzado agrupa todas las apariciones de cada ID y permite buscar por nombre o ID. El jugador asigna manualmente una categoría opcional a cada habilidad de esa rotación. Las categorías disponibles son defensivo, interrupción, poción y abalorio.

**Orden de aplicación.** Incluir o Excluir por ID prevalece sobre la categoría y la base. Según filtro omite las categorías marcadas y respeta el grupo LR1 de cada aparición restante. Los pasos mantienen su orden, tiempos y objetivos. Una habilidad totalmente excluida no se evalúa como error ni provoca reinicios. Las categorías, exclusiones y excepciones son locales y no modifican el LR1 al guardar o exportar.

**Edición.** El contador refleja la rotación completa antes del tramo. No se puede aplicar una selección vacía desde el editor. Se recalcula el tramo activo al aplicar y se desactiva el bucle si queda vacío. Cancelar, cerrar o iniciar un combate descarta el borrador. Restaurar todos los pasos conserva las categorías y restablece la base Todo sin excepciones.

**Historial.** Cada rotación, modo y filtro básico conserva su historial anterior. Dentro de esa combinación se separan las selecciones por las posiciones exactas que cambian respecto a la base, incluso si dos colas tienen la misma longitud. Reglas distintas con los mismos pasos comparten el límite de diez. Las bases diferentes siguen separadas aunque coincidan sus pasos. El primer intento con datos asigna un número a la selección personalizada. Selecciones previas recupera la cola del modo activo mediante excepciones por ID y conserva la clasificación manual actual.

**Aceptación local** · [Filtros](tests/filters.lua) e [integración del panel](tests/report_ui.lua).

- [x] Probar los cuatro filtros básicos, ID repetido en distintos grupos, tiempos simultáneos y restauración de 3000 pasos.
- [x] Excluir por categoría o ID, incluir una excepción y comprobar la nota, la ausencia de omisiones y el reinicio por error.
- [x] Buscar, paginar, cancelar, recuperar selecciones tras recargar y mantener la última configuración aplicada al entrar en combate.
- [x] Separar selecciones del mismo tamaño, conservar los historiales anteriores y sustituir únicamente el intento más antiguo de los diez de la misma selección.

**Pendiente de validación en WoW** · Probar el editor a distintas escalas y la persistencia tras `/reload`. Comprobar en el muñeco los tres modos, la cuenta atrás, los tramos y las exclusiones. Verificar el inicio automático, la repetición desde el informe y la lectura del historial antiguo.

## RF-08

### Medición del adelanto y el retraso

**Implementado · 0.3.0.** El panel indica cuándo empezar el paso y cuánto se desvió el último lanzamiento medido. Usa dos referencias distintas.

| Medida | Cálculo |
|---|---|
| Inicio estimado | Tiempo del evento del log menos la duración registrada. |
| Desfase del lanzamiento | Tiempo de éxito del jugador en el reloj del intento menos tiempo del evento del log. |
| Desfase medio absoluto | Media de los valores absolutos de los desfases medidos. |

Un signo negativo indica adelanto y uno positivo indica retraso. El margen actual de puntualidad incluye desde −0,25 s hasta +0,25 s. Se compara el instante registrado de lanzamiento correcto. La medición no evalúa la duración completa de una canalización.

En un test manual secuencial o híbrido, el primer acierto sincroniza el reloj y queda fuera de las medias. Con inicio automático se usa la entrada en combate o el cero de la cuenta de banda cuando se sincroniza. La preparación queda fuera de las métricas. Con prepull medido se usa el cero programado. El modo cronológico manual toma como referencia el inicio estimado del paso elegido.

**Aceptación**

- [ ] Si el evento de referencia ocurre a los 5,00 s y el jugador lo completa a los 5,40 s, el desfase es +0,40 s aunque el hechizo tenga tiempo de casteo.
- [ ] Un adelanto de 0,30 s y un retraso de 0,30 s producen una media absoluta de 0,30 s.
- [ ] Los saltos y los pasos sin medición no se convierten en aciertos de 0,00 s.

## RF-09

### Informe y comparación de intentos

**Implementado · 0.5.1.** El resumen distingue intentos completos y parciales. Desde él se accede a los detalles o se repite el intento. **Ver tiempos** compara el intento seleccionado con el anterior que coincida en rotación, modo, filtro, tramo, velocidad, tipo de inicio y primer paso. La mejora se calcula solo con los tiempos medidos en ambos. El informe indica si falta un intento compatible o si no hay pasos medidos en común.

**Ver errores** muestra el paso, la habilidad esperada, la ejecutada y el tiempo desde el inicio del intento, incluido el prepull medido si lo hay y excluidos los tres segundos de preparación. Cada error identificado según [RF-10](#rf-10) queda registrado aunque el jugador corrija el paso. La corrección cuenta como un único acierto en **Ver tiempos**. Si el intento termina con un error pendiente, el paso figura como «Error».

**Recuperaciones.** El resumen indica cuántas veces se ha retomado la secuencia. En **Ver tiempos**, «Retoma» identifica la habilidad que permitió continuar. Los pasos anteriores conservan su resultado individual.

**Datos ocultos.** Si WoW oculta la unidad o el hechizo, el evento por sí solo no avanza la secuencia ni suma un error. En cronológico se actualiza primero el reloj y se ignoran los eventos ocultos anteriores a la ventana del paso, que empieza 0,25 s antes de su inicio estimado. Si el paso pendiente recibe un acierto identificable, se registra normalmente. Si sigue sin confirmar al saltarlo, recuperar la posición, vencer su ventana o cerrar el intento, queda «Sin evaluar» y se excluye de la nota.

**Aceptación**

- [ ] En un intento parcial, la mejora se calcula únicamente sobre pasos comunes medidos. Si no los hay se explica por qué.
- [ ] Un paso omitido o saltado permanece identificado aunque el jugador acierte el siguiente.
- [ ] Lanzar una habilidad incorrecta y después la correcta deja visibles ambas acciones sin contar dos aciertos.
- [ ] Si la media absoluta de los pasos comunes baja de 0,35 s a 0,10 s, el informe muestra una mejora de 0,25 s.

## RF-10

### Indicadores visuales y sonoros

**Implementado · 0.4.0.** En híbrido y cronológico, la barra indica el progreso hasta el inicio estimado del siguiente paso pendiente. Se oculta en secuencial y mientras se espera la primera referencia. Los avisos de acierto y error tienen interruptores de sonido independientes, desactivados inicialmente.

El aviso de error se aplica a hechizos fuera de orden que están en la secuencia activa o se han podido asociar a un lanzamiento del jugador. Las acciones filtradas y los eventos duplicados con el mismo identificador se ignoran. Un valor oculto por el juego no se considera un error de ejecución. El registro de errores en el historial pertenece a [RF-09](#rf-09).

| Situación | Aviso en la práctica |
|---|---|
| Hechizo correcto a tiempo | Verde y texto «A tiempo». |
| Habilidad incorrecta | Rojo e identificación de la habilidad esperada. |
| Acierto adelantado | Amarillo y segundos de adelanto. |
| Acierto retrasado | Naranja y segundos de retraso. |

**Aceptación**

- [ ] La barra progresa hasta el inicio previsto del siguiente lanzamiento y se reinicia al cambiar de paso.
- [ ] El resultado puede interpretarse sin depender del color.
- [ ] Los sonidos de acierto y error se pueden activar por separado y se reproducen una sola vez por evento evaluado.

## RF-11

### Evaluación, puntuación e historial

**Implementado · 0.5.0.** Cada personaje guarda los últimos 10 intentos nuevos por combinación de rotación, modo, filtro básico y [selección de pasos](#rf-07). Al guardar el undécimo se sustituye el más antiguo de esos 10. Los intentos vacíos no ocupan espacio. Los informes de la 0.4.2 se conservan aparte, sin atribuirles fechas, errores, rachas ni notas que no se registraron.

**Historial** permite elegir un intento por su fecha de finalización, consultar sus pasos y errores o repetirlo desde su primer paso. Muestra el estado, el tipo de inicio, ambos porcentajes y la nota. La rueda del ratón y las flechas cambian de página.

| Métrica | Cálculo |
|---|---|
| Precisión de rotación | Porcentaje de pasos evaluables acertados a la primera. |
| Precisión temporal | Porcentaje de lanzamientos medidos dentro del margen de puntualidad. |
| Desfase medio absoluto | Distancia media al tiempo de referencia, en segundos. |
| Habilidades incorrectas | Acciones identificadas que difieren de la esperada, tras aplicar los filtros. |
| Omisiones y saltos | Pasos vencidos o ignorados por el jugador, en recuentos separados. |
| Racha | Mayor número de pasos evaluables consecutivos acertados a la primera. |
| Mejora | Variación frente al intento compatible anterior en los pasos comunes. |
| Puntuación global | 0,60 × precisión de rotación + 0,40 × precisión temporal. Se usan los porcentajes sin redondear y se redondea el resultado al entero más cercano, con los empates hacia arriba. |

Un paso con varios errores pierde una sola vez el acierto a la primera. Los saltos y las omisiones también reducen la precisión de rotación. Un acierto corregido puede puntuar en tiempo. El acierto que sincroniza el reloj cuenta para la rotación y queda fuera de la precisión temporal. El cálculo excluye los pasos filtrados, sin evaluar o aún no abordados en un intento parcial. Si faltan pasos evaluables o tiempos medidos, la nota muestra «Sin datos».

**Pruebas locales superadas con `texlua`.** [Evaluación](tests/evaluation.lua) cubre, entre otros casos, 4 aciertos a la primera de 6 pasos y 4 lanzamientos puntuales de 5 medidos, con un resultado reproducible de 72/100. [Integración del informe](tests/report_ui.lua) comprueba la navegación, los filtros, el registro de errores y la recarga simulada. La aceptación en WoW sigue pendiente.

**Aceptación**

- [ ] Consultar intentos anteriores por fecha, rotación y modo, distinguir parciales y completos, y ver la evolución de las métricas.
- [ ] Mostrar la cantidad de pasos evaluados. Los pasos excluidos, protegidos o posteriores al final de un intento parcial no generan penalizaciones.
- [ ] Cuando falten datos, indicar «Sin datos». Antes de activar la puntuación global, documentar la fórmula y comprobar que el mismo intento genera el mismo resultado.

## RF-12

### Importador web de Warcraft Logs

**Implementado · 0.8.0 en desarrollo, pendiente de validación real.** El [servidor Node.js](server/index.mjs) y el [Worker para Sites](sites/worker.mjs) comparten el [gestor de solicitudes](server/handler.mjs). Ambos usan OAuth `client_credentials` y la API pública `/api/v2/client`. Los jugadores no inician sesión. Las credenciales y el token permanecen en el servidor. El token se reutiliza en memoria hasta poco antes de su caducidad. Ante un 401, se intenta renovar una vez y repetir la misma consulta.

La web envía el código del informe a `POST /api/report` y el código y la selección a `POST /api/casts`. El servidor valida el formato y vuelve a leer los participantes y los límites del pull antes de solicitar eventos. No almacena los informes entre peticiones. Solo admite consultas predefinidas, limita el cuerpo a 2 KiB y procesa hasta seis consultas de importación simultáneas por proceso Node.js o instancia del Worker. Este límite no es una cuota global de tráfico. La [demo](README.md#importador-web-en-desarrollo) funciona sin credenciales ni consultas externas.

**Arquitectura de Sites.** El [generador](scripts/build-sites.mjs) empaqueta el Worker y los recursos de la interfaz en un módulo ESM. El navegador solo recibe HTML, CSS y JavaScript de cliente. El Worker obtiene las credenciales del entorno de ejecución y valida el origen de las peticiones del navegador con la propia URL del Site. Solo reutiliza el token dentro del mismo entorno. No comparte promesas de red entre solicitudes ni necesita almacenamiento persistente.

1. Validar enlaces HTTPS de informes de Warcraft Logs y reconocer `fight`, `source`, `start` y `end` en la consulta o el fragmento. Los tiempos del enlace son milisegundos desde el inicio del informe.
2. Seleccionar jefe, pull, jugador y especialización. Usar la posición del jugador en la lista de participantes para proponer su especialización cuando se reconoce. Pedir selección manual en caso de duda.
3. Elegir combate completo, tramo inicial o intervalo en segundos. Mantener el cero del pull y el orden de eventos con igual tiempo. Limitar el prepull a 60 s y evitar mezclarlo con el combate anterior.
4. Contar solo confirmaciones `cast` del jugador. Estimar la duración a partir de un `begincast` compatible, o poner 0 si no se puede asociar. Señalar posibles duplicados y efectos automáticos cuando haya datos. No todos los efectos son identificables.
5. Revisar tiempos, ID, nombre, duración, objetivo y número de pasos. Los objetivos sin evidencia suficiente quedan como desconocidos. Permitir corregirlos, retirar apariciones individuales y asignar grupos R, U e I por ID o excluirlos.
6. Generar y copiar LR1, respetando los límites del lector Lua. Todos los códigos generados llevan el marcador fijo `LogRotationShare:1:1` de [RF-14](#rf-14). La web permite abrir el combate original por separado. El LR1 excluye los nombres e identificadores de origen. Las credenciales nunca se incorporan al código o al repositorio.

**Aceptación local** · [Conversión y transporte](tests/importer.mjs), [interfaz simulada](tests/importer_ui.mjs) y [lector Lua](tests/import_web.lua).

- [x] Probar páginas vacías e intersecciones en la frontera, manteniendo los simultáneos. Abortar ante un cursor bloqueado.
- [x] Respetar el final del combate anterior aunque no tenga jefe. Si comparte el instante cero con el siguiente, conservar el lanzamiento del nuevo pull.
- [x] Comprobar con [respuestas simuladas](tests/reader.mjs) el uso del token, el destino de las consultas y el rechazo de credenciales vacías antes de enviar datos.
- [x] Verificar tiempos de recorte, prepull, inicio y éxito, jugador ajeno y límite final.
- [x] Leer el LR1 generado en Lua y comprobar los cuatro filtros básicos y la anonimización al compartir.
- [x] Detectar enlaces inválidos, intervalos vacíos, errores de permisos y códigos demasiado largos con respuestas simuladas.
- [x] Probar [OAuth y el servidor local](tests/server.mjs), la renovación del token, el acceso a archivos y el rechazo de solicitudes incorrectas sin revelar secretos.
- [x] Probar el [Worker generado](tests/sites.mjs), verificar que no expone secretos, rechazar accesos desde otros orígenes y comparar el LR1 con el del servidor local usando datos simulados.
- [x] Desplegar el Worker en un Site privado accesible solo para el propietario.
- [x] Si falta alguna credencial, avisar en la portada y ofrecer el ejemplo sin consultar Warcraft Logs. Recuperar el formulario al desplegar con ambas claves.
- [x] En la vista previa, generar el LR1 de los 48 pasos de ejemplo de Sagrado con 3 s de prepull y comprobar su copia en el navegador.
- [ ] Validar en el Site privado las rutas de informe y lanzamientos con los secretos de ejecución y la conexión real a Warcraft Logs.
- [ ] Comprobar un informe real paginado, comparar con Warcraft Logs y validar el portapapeles en navegador y la práctica en WoW.

**Referencias de integración** · [OAuth de Warcraft Logs](https://www.warcraftlogs.com/api/docs), [combates](https://www.warcraftlogs.com/v2-api-docs/warcraft/reportfight.doc.html), [eventos](https://www.warcraftlogs.com/v2-api-docs/warcraft/report.doc.html) y [consulta del SDK](https://github.com/RPGLogs/RPGLogsApiSdk/blob/master/src/queries/getReportFights.graphql).

## RF-13

### Entrenamiento avanzado

**Implementado · 0.6.2.** En **Opciones de práctica → Tramo de práctica** se puede elegir la rotación completa, los primeros 30, 60 o 90 segundos o un intervalo manual. Los tramos rápidos incluyen todos los pasos anteriores al cero y terminan a los 30, 60 o 90 segundos de combate. Se conservan los pasos cuyo tiempo de éxito es mayor o igual al inicio y estrictamente menor que el final. Las entradas manuales admiten segundos negativos y precisión de milisegundos. Una selección vacía o inválida no sustituye la anterior.

**Bucle.** Se activa expresamente desde **Empezar práctica** con un muñeco reconocido. Cada vuelta parte del primer paso del tramo y respeta el modo y la preparación elegidos. El prepull medido usa el cero del combate si el intervalo lo abarca y el comienzo del intervalo en tramos interiores. Resolver el último paso inicia la siguiente vuelta. Salir de combate con el muñeco mantiene el bucle. Terminar, cerrar, cambiar de objetivo o iniciar un encuentro lo detiene. El inicio automático normal ignora la selección.

**Historial.** Cada vuelta conserva su resultado en el límite existente de diez intentos por rotación, modo, filtro básico y selección de pasos. Los parciales conservan el final previsto del tramo. No se guarda una espera vacía. Solo se comparan intentos del mismo tramo, ritmo, inicio, modo, filtro y primer paso. Los registros sin límites siguen representando la rotación completa. Repetir desde el informe recupera los límites y la preparación para una sola pasada.

**Aceptación en simulación**

- [x] Los tres modos limitan tarjetas, avisos, avance por reloj, saltos y aciertos al tramo. El informe al 100 % conserva los tiempos originales.
- [x] Verificar los tres cortes rápidos, los límites exactos, acciones simultáneas, datos antiguos y la recuperación de un parcial tras recargar.
- [x] Repetir con preparación, prepull y sin espera. Un éxito duplicado no avanza otra vuelta. Cancelar retira las actualizaciones y eventos temporales.

**Validación pendiente en WoW** · Probar los tres modos en el muñeco, repetir tras salir de combate y verificar la cancelación, el cambio de objetivo, las cuentas y la legibilidad del historial a distintas escalas.

**Implementado · 0.6.3.** En **Opciones de práctica → Ritmo y errores**, elegir 50 %, 75 %, 90 %, 100 % o 125 %. La velocidad predeterminada es 100 % y el reinicio está desactivado. Ambos ajustes son temporales por rotación. El inicio automático conserva el ritmo del combate, sin pausa ni reinicio por error.

**Reloj.** Los límites del tramo se aplican sobre el LR1 original. Para las tarjetas, la barra, los avisos, las ventanas cronológicas y la evaluación, convertir los tiempos de inicio y de éxito a milisegundos de práctica multiplicando por 100 y dividiendo por el porcentaje elegido. Redondear al milisegundo. La preparación, el mínimo de prepull y el margen inclusivo de ±250 ms permanecen en tiempo real. Ampliar el prepull si el primer aviso lo requiere.

**Reinicio opcional.** Solo una habilidad incorrecta que ya se registraría como error guarda el parcial y reinicia el intento con la misma preparación, primer paso, tramo y velocidad. La vuelta solo cambia al completarla. Saltos, omisiones, desfases, eventos duplicados, acciones filtradas y datos ocultos quedan excluidos. Se mantiene el límite de diez resultados por rotación, modo, filtro básico y selección de pasos.

**Aceptación en simulación**

- [x] Pausar conserva el paso y detiene las actualizaciones periódicas, la cuenta, el avance y la evaluación. Reanudar excluye la espera del reloj y de los tiempos de error.
- [x] Resumen, historial y detalle indican el ritmo. Repetir recupera la velocidad. Los informes antiguos equivalen al 100 % y solo se comparan velocidades iguales.
- [x] Un error guarda un único parcial y repite la preparación o el prepull. Los inicios automáticos mantienen el 100 % y no reinician por error.

**Validación pendiente en WoW** · Probar los cinco ritmos y los tres modos en el muñeco, pausar en plena cuenta, reiniciar en bucle y revisar las columnas del historial tras recargar. Confirmar el inicio automático durante un combate real.

**Propuesto** · Seleccionar una fase por su nombre cuando existan marcas de fase. El intervalo manual sigue disponible.

## RF-14

### Edición, organización e intercambio

**Implementado · 0.6.1.** Fuera de combate, **Rotaciones → ... → Exportar** abre la revisión del perfil elegido. Muestra el tipo de secuencia, la especialización, el número de pasos, los tiempos extremos y los datos excluidos. **Seleccionar código** prepara el texto para que el jugador lo copie manualmente. Cerrar, cambiar de vista o entrar en combate limpia el campo.

**Privacidad.** El exportador valida el LR1 y genera una copia completa a partir de la especialización y los pasos. Siempre sustituye los identificadores de informe, combate y jugador por el marcador fijo `LogRotationShare:1:1` o `LogRotationLocal:1:1` para un opener grabado. Los unos son valores de compatibilidad. Quedan fuera el nombre local, los GUID, las credenciales, los atajos, los filtros y los intentos. El original permanece intacto. No se envían datos automáticamente.

**Aceptación en simulación**

- [x] Conservar los tiempos relativos, incluidos los negativos y simultáneos, el orden, la especialización, las habilidades, las duraciones, los objetivos y los grupos independientemente del filtro.
- [x] Exportar y volver a exportar sin identificadores de origen. Detectar códigos dañados y preservar la selección y el historial.
- [x] Recibir un [opener grabado](#rf-17) en otro personaje sin Warcraft Logs. Mostrar sus atajos locales y crear un historial independiente. Reimportarlo conserva los intentos del receptor.

**Pendiente de validación en WoW** · Copiar un código corto y otro largo entre dos personajes. Comprobar la selección de texto, la entrada en combate, los atajos y la conservación del historial tras recargar.

**Propuesto · 0.9.0.** Organizar por clase y especialización y mostrar jefe, dificultad, jugador y fecha cuando estén disponibles en el original.

- [ ] Duplicar y editar sin modificar el original. Si cambia la secuencia, separar los resultados.
- [ ] Añadir códigos comprimidos y rechazar datos dañados conservando la lectura de LR1.

## RF-15

### Instalación, compatibilidad y publicación

**Parcial · 0.3.0 → 1.0.0.** El [instalador local](scripts/install-local.sh) admite copia, enlace de desarrollo, consulta de ubicación y desinstalación. La versión estable requiere comprobar el flujo completo dentro de WoW Retail y preparar la distribución en CurseForge.

**Aceptación**

- [ ] Probar instalación limpia, actualización, recuperación ante fallo y desinstalación. Al retirar un enlace se conserva el código fuente.
- [ ] Verificar que la actualización conserva rotaciones y resultados compatibles.
- [ ] Probar con muñeco y en banda, en los tres modos, con entrada y salida de combate, recarga de interfaz y cambios de especialización.
- [ ] Comprobar la respuesta ante valores protegidos, los tiempos de actualización y el consumo de recursos en combates largos.
- [ ] Revisar el ZIP con una instalación limpia, incluir los archivos declarados en el TOC y excluir datos personales, ejemplos privados y credenciales.
- [ ] Confirmar que la versión publicada en CurseForge se puede descargar e instalar.

## RF-16

### Acceso desde el minimapa

**Implementado · 0.5.1.** El clic izquierdo abre o cierra Entrenar. El derecho permite acceder a Entrenar, Rotaciones, Historial, Ajustes, Iniciar test y Cuenta atrás. Durante un intento, el menú permite volver a la práctica o terminarla de forma explícita.

El botón nativo `LogRotationMinimapButton` se crea como en la 0.4.1 al recibir `PLAYER_LOGIN` o `PLAYER_ENTERING_WORLD`, sin temporizadores ni registro en librerías externas. Usa el icono propio de la 0.4.2 y el menú actual. Si falla la carga de la textura, se utiliza el icono de la 0.4.1.

La dirección se guarda por personaje. Si un agrupador mueve el botón a su barra, LogRotation respeta su anclaje al entrar en el mundo y al cambiar el tamaño del minimapa. `/logrot minimap` reintenta la creación y restablece la posición del botón independiente. Si está en otro contenedor, informa al jugador y conserva la posición guardada.

El repositorio conserva el [icono original](assets/LogRotation.png) en PNG de 1254 × 1254 px. El README muestra una vista previa de 256 × 256 px. El minimapa y la lista de addons comparten la textura `LogRotation/Icon.tga` de 128 × 128 px. Solo esta última se instala con el addon.

**Aceptación en WoW**

- [ ] Comprobar que la lista de addons y el minimapa muestran el mismo icono de LogRotation tras instalar por copia o enlace.
- [ ] Tras `/reload`, verificar que el icono aparece una sola vez en la posición guardada sin ejecutar `/logrot minimap`. Repetir con un agrupador que recoja botones nativos. Comprobar que conserva el anclaje en su barra y responde a ambos clics.
- [ ] Ocultar el botón independiente y ejecutar `/logrot minimap`. Verificar que reaparece una sola vez y responde a ambos clics.
- [ ] Abrir y cerrar Entrenar con clic izquierdo. Usar clic derecho para acceder a cada panel, al test y a la cuenta atrás.
- [ ] Abrir Historial sin intentos y comprobar que se explica cómo obtener el primer resultado.
- [ ] En el muñeco, comprobar que el clic izquierdo conserva el paso y el reloj. Terminar desde el menú después de un acierto y revisar el resumen.
- [ ] Arrastrar el botón sin abrir paneles, recargar la interfaz, verificar su posición y recuperarla con `/logrot minimap`.

## RF-17

### Grabar y practicar un opener propio

**Implementado · 0.6.0 para grabación y práctica.** El jugador puede convertir su propia apertura de combate en una rotación de referencia desde el juego, incluso si todavía no ha importado ninguna rotación.

1. Fuera de combate, seleccionar un muñeco reconocido y elegir **Grabar opener** en Rotaciones o en la primera pantalla si no hay perfiles.
2. Lanzar la apertura. El primer lanzamiento propio confirmado marca el tiempo cero. El addon conserva el orden y los tiempos relativos de los siguientes lanzamientos identificables.
3. Pulsar **Detener**. Revisar las habilidades, los intervalos y los avisos de captura incompleta. Darle un nombre y guardar la secuencia o descartarla.
4. Fuera de combate, pulsar **Guardar y practicar** y después **Empezar práctica** para repetir la apertura en modo secuencial, cronológico o híbrido. En los modos con reloj se muestra el [desfase](#rf-08). Cada repetición genera un [intento comparable](#rf-09) y conserva la grabación original.
5. Para [compartir la grabación](#rf-14), abrir su menú en **Rotaciones** y elegir **Exportar**.

**Criterio de captura.** Solo se registran pares de `UNIT_SPELLCAST_SENT` y `UNIT_SPELLCAST_SUCCEEDED` del jugador con el mismo GUID e ID de hechizo legibles. Se usa el instante del éxito. No se deducen identificadores protegidos ni se registra el nombre del objetivo. Si se omiten acciones o quedan envíos pendientes al detener, se avisa al revisar. Un éxito sin envío puede ser un efecto automático o un lanzamiento legítimo sin correlación.

**Guardado.** Cada grabación crea un perfil nuevo. La secuencia se valida con el lector LR1, con el marcador local `LogRotationLocal`, sin datos de Warcraft Logs. Los pasos se conservan en el grupo principal, con objetivo desconocido y duración cero. Los GUID se descartan al detener. La captura se detiene al alcanzar los límites de LR1, cambiar de especialización o empezar un encuentro. Cerrar conserva el borrador no vacío hasta recargar o terminar la sesión.

**Aceptación en simulación**

- [x] Preparar una grabación y entrar en combate con el inicio automático activado evita que arranque a la vez la práctica de otra rotación. Al terminar o cancelar se conserva la preferencia anterior.
- [x] El tiempo de espera antes del primer lanzamiento queda fuera de la secuencia. Dos usos reales de la misma habilidad se conservan y los eventos duplicados de un lanzamiento cuentan una sola vez.
- [x] Si WoW oculta datos necesarios para identificar un lanzamiento, se advierte al revisar la captura. Una grabación vacía o descartada deja intactas las rotaciones guardadas.
- [x] Tras recargar la interfaz, se puede seleccionar la grabación, practicarla dos veces y comparar ambos intentos sin alterar los tiempos originales.

**Pendiente de validación en WoW**

- [ ] Verificar en el muñeco instantáneos, canalizaciones, lanzamientos cancelados, restricciones de combate, intervalos y comparación de dos intentos tras `/reload`.
- [ ] Al compartir la grabación, el destinatario obtiene la misma secuencia y empieza con su propio historial vacío.

## Requisitos del proceso de desarrollo

**Configurado en el repositorio (no es una funcionalidad del addon).** Las reglas de trabajo y la coordinación de los siete especialistas se mantienen en [AGENTS.md](AGENTS.md) y [.codex/agents](.codex/agents). Los cambios se revisan contra los RF afectados y deben registrar por separado la evidencia de pruebas automatizadas y las comprobaciones pendientes en WoW. Las decisiones relevantes de diseño o riesgo de pérdida de información requieren autorización del propietario, igual que publicar en CurseForge. La configuración de agentes no modifica la versión de referencia ni el estado de aceptación de los RF anteriores.

El coordinador debe evitar análisis duplicados y limitarse por defecto a dos subagentes simultáneos. Selecciona el modelo por subtarea cuando el cliente lo permita y conserva las comprobaciones de calidad. La entrega identifica los agentes utilizados y sus modelos cuando sean verificables.

## Publicación y distribución

Implementado: empaquetado basado en TOC e icono, versión automática, notas de CHANGELOG, comprobación local y preflight de CurseForge. Credenciales locales excluidas de Git. Publicación solo con autorización. Pendiente de pruebas de ejecución y validación remota.
