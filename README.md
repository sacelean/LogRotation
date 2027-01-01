<a href="assets/LogRotation.png"><img src="docs/LogRotation.png" alt="Ver el icono original de LogRotation" width="72" align="right"></a>

# LogRotation

Addon para World of Warcraft Retail que permite practicar una secuencia de hechizos y comparar los tiempos de lanzamiento con los de un registro de combate o de tu propio opener.

**LogRotation 0.7.0 para Retail** · Versión de desarrollo con filtros avanzados, atajos de macros, barras de terceros y cuenta de banda. Pendiente de validación en WoW y sin publicar en CurseForge.

[Funcionalidades y hoja de ruta](ROADMAP.md) · [Requisitos y criterios de aceptación](REQUISITOS.md)

## Primera práctica

1. Desde la raíz del repositorio, ejecuta `./scripts/install-local.sh`. Elige una copia para jugar o un enlace simbólico para desarrollar.
2. Abre el addon desde el minimapa o con `/logrot`. Fuera de combate, puedes [grabar un opener](#grabar-tu-opener) o pulsar **Importar rotación**. Pega el código LR1, dale un nombre si quieres y pulsa **Importar**. Puedes probar el [importador web](#importador-web-en-desarrollo).
3. En **Entrenar**, revisa las habilidades y elige el modo. Para practicar en el muñeco, prueba **Híbrido**. La secuencia espera a que aciertes y mide tu desfase desde el primer acierto.
4. Pulsa **Empezar práctica**. Durante el intento manual puedes **Pausar**, **Saltar** o **Terminar**. El menú **...** permite reiniciar o salir del entrenamiento.

**JEFE** aparece en dorado y **ADD** en azul, con el borde del icono a juego. El icono más grande y con el borde más grueso corresponde al paso actual. La etiqueta indica el objetivo de la rotación importada. Si el registro no lo especifica, queda en blanco.

Una línea entre dos habilidades consecutivas anticipa un cambio de objetivo. La línea azul indica que vas a pasar al add y la dorada, que vuelves al jefe. Al llegar al paso verás **CAMBIA AL ADD** o **CAMBIA AL JEFE** entre Saltar y Terminar, incluso con un solo icono visible. Solo se comparan los pasos consecutivos del filtro elegido.

### Teclas y botones del ratón

LogRotation busca tus atajos automáticamente en las barras de **Blizzard, ElvUI, Bartender4 y Dominos**. Si tienes la misma habilidad en un botón directo y en una macro, la tarjeta da preferencia al botón directo.

- Una macro sencilla como `/lanzar Sanar` o `/cast [@mouseover,help,nodead][] Sanar` puede mostrar su tecla. En el segundo ejemplo, `[]` permite lanzar el mismo hechizo sin pasar el ratón por un aliado.
- Si la macro cambia de hechizo, exige un modificador sin alternativa o usa una secuencia, su tecla queda en blanco. Para comprobar un atajo, prueba con un botón directo o una macro de un solo lanzamiento con nombre único.
- Cambia la tecla, la macro o la página fuera de combate y comprueba la vista previa. Durante el combate se mantiene la última lectura completada. Si haces el cambio justo al entrar, puede verse la tecla anterior hasta salir de combate.

### Filtros avanzados

En **Entrenar → Opciones de práctica → Filtros avanzados** puedes practicar solo las habilidades que te interesan. El editor muestra cuántos pasos quedan y cuántas veces aparece cada habilidad.

1. Elige la base. **Rotación principal** incluye los pasos principales. **Con utilidades** o **Con objetos** añade ese grupo. **Todo** parte de la secuencia completa.
2. Busca una habilidad por nombre o ID y asígnale una categoría si quieres. El formato LR1 solo identifica los grupos básicos, así que tú decides qué habilidades son defensivos, interrupciones, pociones o abalorios. La clasificación se guarda en esa rotación de tu personaje.
3. Marca las categorías que quieres excluir. **Según filtro** respeta la base y esas exclusiones. **Incluir** o **Excluir** tiene prioridad y afecta a todas las apariciones del ID. Por ejemplo, puedes quitar todos los defensivos y mantener uno concreto con **Incluir**.
4. Pulsa **Aplicar filtros**. El asterisco junto al filtro indica que la selección cambia los pasos de la base. Las habilidades retiradas no provocan errores, omisiones ni reinicios. Los tiempos originales se conservan.

**Restaurar todos los pasos** elige Todo y quita las exclusiones y excepciones sin borrar las categorías. **Selecciones previas** recupera los pasos de un historial del modo actual como excepciones por habilidad. En ambos casos revisa el resultado y pulsa **Aplicar filtros**. Si cancelas o empieza el combate, se sigue usando la selección anterior.

### Cuenta atrás en el muñeco

Selecciona un muñeco de entrenamiento y pulsa **Empezar práctica**. Por defecto verás **3, 2, 1** en grande sobre el panel. Solo tú ves el aviso. El addon no envía mensajes al grupo.

En **Opciones de práctica** puedes cambiar el filtro de habilidades y el paso inicial. El menú **Inicio** ofrece estas opciones.

- **Preparación (3 s)** te da tiempo para colocarte. Los lanzamientos durante la cuenta se ignoran. Al terminar, Híbrido y Secuencial esperan tu primer acierto para sincronizar el reloj. Cronológico arranca en el paso elegido. Si cambias de objetivo o empieza un encuentro durante la preparación, se cancela sin guardar un intento.
- **Sin cuenta atrás** empieza al pulsar el botón.
- **Prepull 3 s, 5 s o 10 s** mide también el primer lanzamiento respecto al cero programado. Sustituye la preparación. Si la rotación empieza antes, puedes lanzar esas habilidades y verás los números en los últimos segundos. Cambiar de objetivo retira el aviso y mantiene el intento.

La preparación y los números grandes solo aparecen con un muñeco reconocido. Contra un jefe, sin objetivo o si WoW oculta su identidad, el inicio predeterminado es inmediato. El inicio automático en combate se configura en **Ajustes**, requiere la especialización de la rotación y nunca añade la preparación.

### Seguir la cuenta de banda

En **Ajustes**, activa **Iniciar al entrar en combate** y marca **Seguir la cuenta atrás de banda**. Esta segunda opción viene desactivada y se guarda por personaje. Para probarla, selecciona una rotación de tu especialización y espera la cuenta nativa de WoW dentro de una banda.

- El panel muestra **Banda** y usa el tiempo restante que comunica WoW. Por ejemplo, si quedan 3 segundos, el paso de −5 s queda fuera de la nota y el de −1,5 s entra en el intento.
- La referencia es el cero de la cuenta, incluso si se inicia el combate antes. Se aplica el filtro de habilidades y se usa la rotación completa al 100 %. Se respetan las prácticas manuales y las grabaciones en curso.
- Si se cancela o sustituye una cuenta, se conserva lo que hayas practicado. Una espera vacía no ocupa una plaza en el historial.
- Si WoW oculta los segundos o el addon de banda usa una cuenta privada, se mantiene el inicio habitual al entrar en combate. LogRotation no inicia cuentas ni envía mensajes al grupo.

El historial identifica estos intentos como **Banda** y los compara con otros inicios de banda compatibles. **Repetir intento** usa un prepull local con la duración recibida, sin enviar una cuenta a la banda.

## Importador web en desarrollo

La web **0.8.0** convierte un informe público de Warcraft Logs en una rotación compatible con el addon **0.7.0**. El jugador no necesita iniciar sesión en Warcraft Logs para consultar informes públicos. El primer despliegue en ChatGPT Sites es privado y solo el propietario puede abrirlo. Hasta configurar las credenciales se muestra **Probar con un ejemplo** y se oculta el formulario de informes reales. Queda pendiente contrastar un informe real con la práctica en WoW.

1. Abre la web, pega un enlace de Warcraft Logs y pulsa **Abrir informe**. Si quieres explorar los controles sin enviar consultas, pulsa **Probar con un ejemplo**.
2. Elige jefe, pull, jugador y especialización. La web aprovecha los datos que ya aparecen en el enlace. El enlace ficticio `https://www.warcraftlogs.com/reports/DemoLogRotation1?fight=last&source=12&start=545000&end=550000` selecciona los segundos 5 a 10 del último pull del ejemplo.
3. Elige el combate completo, los primeros 30, 60 o 90 segundos o un intervalo. El cero es el pull. Un tramo de 5 a 10 s conserva el tiempo de cada lanzamiento y deja fuera el segundo 10. Si empiezas en 0, puedes incluir hasta 60 s de prepull.
4. En **Revisar rotación**, corrige los objetivos que necesites. Los marcadores de simultaneidad, posible duplicado o activación automática sirven para revisar cada lanzamiento. Desmarca una fila para quitarla del código. En **Filtrar habilidades y asignar grupos** puedes excluir un ID completo o asignarlo a Principal, Utilidad u Objeto. Las vistas de revisión solo cambian lo que ves.
5. Pulsa **Copiar código** y pégalo en **/logrot → Rotaciones → Importar rotación**. Para practicar todas las filas incluidas, elige **Todo** en WoW.

**Privacidad.** El LR1 conserva la especialización, los tiempos, los hechizos, los tipos de objetivo y los grupos. Omite nombres e identificadores del informe, el combate y el jugador. Para guardar la referencia original usa **Ver combate en Warcraft Logs** antes de salir de la web. En WoW puedes dar un nombre a la rotación al importarla.

### Preparar ChatGPT Sites

La misma interfaz funciona con [un Worker para Sites](sites/worker.mjs) y con el servidor local. Los dos usan la misma validación de informes, el mismo lector de Warcraft Logs y el mismo generador LR1. El addon y la demo sin conexión se mantienen separados.

1. Desde la raíz, ejecuta `node scripts/build-sites.mjs` con Node.js 24. Genera y valida `releases/sites/server/index.js` sin instalar paquetes, crear un Site ni acceder a Warcraft Logs.
2. Ejecuta `node --test tests/sites.mjs tests/importer_ui.mjs` para comprobar los dos adaptadores con el mismo informe simulado. Las pruebas no publican nada.
3. Para actualizar LogRotation, reutiliza el Site privado ya registrado y conserva su `.openai/hosting.json` en el repositorio de Sites. El manifiesto debe contener el `project_id` asignado por Sites, sin `static`. No se necesitan base de datos, almacenamiento de archivos, túnel ni dominio propio.
4. En la copia de Sites utiliza las carpetas `web/`, `server/`, `sites/` y el script `scripts/build-sites.mjs`. Configura `WCL_CLIENT_ID` y `WCL_CLIENT_SECRET` como secretos de ejecución de Sites. Nunca copies `.env.wcl` al proyecto alojado. Tras añadir o cambiar las claves, vuelve a desplegar en privado para que entren en vigor. Que aparezca el formulario indica que hay dos valores configurados. Para comprobar que son válidos, abre un informe público y revisa sus lanzamientos.
5. Con el manifiesto ya configurado, ejecuta `node scripts/build-sites.mjs --hosting`. Prepara `dist/server/index.js` y `dist/.openai/hosting.json`. La compilación no publica la web. Antes de abrir el acceso público, comprueba el informe, el portapapeles y el LR1 en WoW con una versión privada.

**Consumo.** El Worker sirve HTML, CSS y un archivo JavaScript. Abrir el informe y revisar el tramo añaden una solicitud cada uno. El tráfico real también puede incluir recargas, reintentos y solicitudes del navegador. Consulta los [límites y costes de Sites](https://learn.chatgpt.com/docs/sites/usage-and-cost) antes de publicar.

### Configurar el servidor local

Usa Node.js 24 desde la raíz del proyecto. No se necesitan paquetes adicionales. Solo quien aloja la web configura las credenciales.

1. Crea un cliente para la [API pública de Warcraft Logs](https://www.warcraftlogs.com/api/docs) con el flujo `client_credentials`.
2. Copia `.env.wcl.example` a `.env.wcl` si aún no existe. Rellena `WCL_CLIENT_ID` y `WCL_CLIENT_SECRET` en ese archivo local. Está excluido de Git. No pegues la clave en el chat ni la guardes dentro de `web/`.
3. Ejecuta `node --env-file=.env.wcl server/index.mjs` y abre [LogRotation en tu equipo](http://127.0.0.1:8123). El servidor escucha en la interfaz local. Puedes cambiar `PORT` en el archivo.
4. Si lo alojas detrás de un proxy HTTPS, indica el origen público exacto en `PUBLIC_ORIGIN` y dirige tanto la web como `/api/` al proceso Node. Configura límites de peticiones en el proxy antes de abrirlo al público.

**Demo sin credenciales.** Ejecuta `node server/index.mjs` y elige el ejemplo. Para generar una copia autónoma ejecuta `node scripts/demo-web.mjs` y abre `releases/LogRotation-0.8.0-demo.html`. El HTML autónomo solo trabaja con el ejemplo.

### Comprobar la integración

Ejecuta `node --test tests/*.mjs`. Las pruebas locales usan respuestas simuladas de Warcraft Logs, un servidor HTTP local y el lector del addon con `texlua`. Puedes indicar otro intérprete con `LUA`.

La prueba real es opcional. Con las credenciales ya configuradas, define `WCL_REPORT_URL` en el entorno local con un enlace público que incluya `fight` y `source`. Ejecuta `WCL_LIVE=1 node --env-file=.env.wcl --test tests/reader.mjs` para leer el combate completo sin imprimir los datos del jugador. La prueba también admite un token existente mediante `WCL_ACCESS_TOKEN` y `WCL_API` (`client` o `user`). Esa opción de diagnóstico no cambia el acceso público de la web.

## Ajustar el ritmo y practicar sin errores

Abre **Entrenar → Opciones de práctica → Ritmo y errores**. Elige **50 %, 75 %, 90 %, 100 % o 125 %** y pulsa **Aplicar ritmo**. Al 50 %, dos habilidades separadas por un segundo en el registro quedan a dos segundos en la práctica. La cuenta atrás y el margen de ±0,25 s siguen en segundos reales. Los tiempos de reutilización de WoW tampoco cambian.

- **Pausar** detiene la cuenta, la barra y el avance. Mientras estás en pausa se ignoran los lanzamientos y los saltos. **Reanudar** conserva el paso y descuenta la espera.
- **Reiniciar al equivocarme** está desactivado por defecto. Si lanzas una habilidad incorrecta, verás cuál se esperaba. Se guarda el intento parcial y se repite la preparación desde el primer paso elegido. En bucle se repite la misma vuelta. Saltar, omitir un paso, adelantarse, retrasarse o recibir datos ocultos de WoW no provoca el reinicio.

Los ajustes se restablecen al cambiar de rotación o recargar. El inicio automático, también con cuenta de banda, sigue al 100 %, sin pausa ni reinicio por error.

## Practicar un tramo en bucle

1. Abre **Entrenar → Opciones de práctica → Tramo de práctica**.
2. Elige **Primeros 30 s**, **Primeros 60 s** o **Primeros 90 s**. Incluyen el prepull y cuentan desde el segundo cero del combate. En un opener grabado, el cero corresponde al primer lanzamiento confirmado.
3. Para practicar otra parte, elige **Personalizado** y escribe los segundos de inicio y fin. Puedes usar tiempos negativos y hasta tres decimales. De 30 a 60 entran los lanzamientos confirmados desde el segundo 30 hasta justo antes del 60.
4. Si quieres repetir, marca **Repetir en bucle**, pulsa **Aplicar tramo**, selecciona un muñeco reconocido y pulsa **Empezar práctica**.

Cada vuelta empieza en el primer paso del tramo y repite la preparación o el prepull elegido. Con **Sin cuenta atrás**, la siguiente empieza al terminar el último paso. El bucle continúa al salir de combate con el muñeco. Pulsa **Terminar** para ver el resultado. Cerrar la ventana, cambiar de objetivo o empezar un encuentro también detiene el bucle.

La selección de tramo es temporal. Elige **Rotación completa** para quitarla. Cambiar de rotación o recargar también la restablece. Cambiar el filtro recalcula los pasos y avisa si el tramo queda vacío. El inicio automático en combate sigue la rotación completa. Los accesos manuales del minimapa y los comandos de test hacen una sola pasada.

Cada vuelta ocupa uno de los diez últimos intentos de la rotación, modo y filtro. Si paras durante la preparación, se muestra la última vuelta completada, si la hay. **Repetir intento** desde el informe recupera el tramo, la velocidad y la preparación para una sola pasada.

## Grabar tu opener

1. Selecciona un muñeco de entrenamiento reconocido fuera de combate y pulsa **Rotaciones → Grabar opener**. Si aún no tienes rotaciones, también puedes hacerlo desde **Entrenar**.
2. Lanza tu apertura. La primera habilidad confirmada marca el cero. El panel muestra el número de pasos y la última habilidad. El inicio automático de prácticas queda suspendido mientras grabas o revisas.
3. Pulsa **Detener** o escribe `/logrot stop`. Revisa las habilidades, el tiempo acumulado y el intervalo entre pasos. Usa las flechas o la rueda para cambiar de página.
4. Fuera de combate, ponle un nombre y pulsa **Guardar y practicar**. Se crea una rotación independiente con su propio historial. Elige el modo en **Entrenar** y pulsa **Empezar práctica**.

**Captura incompleta** indica que hubo acciones ocultas o sin confirmar. Solo se incluyen los lanzamientos propios cuyo envío y éxito coinciden. Esto puede dejar fuera alguna habilidad real. Los tiempos indican cuándo se confirmó el lanzamiento y no se asignan objetivos JEFE o ADD a la grabación.

**Descartar** deja intactas tus rotaciones. Si cierras la ventana, se detiene la grabación y los pasos se pueden recuperar desde **Rotaciones → Revisar opener** hasta salir del juego o hacer `/reload`. Guarda antes de recargar. Un cambio de especialización o el inicio de un encuentro también detienen la captura.

## Gestionar rotaciones

Pulsa **Cambiar** o abre **Rotaciones**. Elige un nombre para volver a Entrenar con esa secuencia. El menú **...** de cada fila permite exportar, renombrar o borrar con confirmación. Si entras en combate con una importación a medias, vuelve a **Importar rotación** al terminar para recuperar el borrador durante la misma sesión.

## Compartir una rotación

1. Fuera de combate, abre **Rotaciones** y elige **... → Exportar** en la fila que quieras compartir. Puedes exportar una grabación propia o una secuencia importada sin cambiar la selección activa.
2. Revisa la especialización, la cantidad de pasos y los tiempos inicial y final. Pulsa **Seleccionar código** y usa el atajo de copiar. Si el código es demasiado largo para un mensaje, puedes pasarlo en un archivo de texto.
3. En el otro personaje, abre **Rotaciones → Importar rotación**, pega el código LR1, elige un nombre y pulsa **Importar**. El receptor practica con sus propios atajos y su propio historial.

Se comparte la **secuencia completa**, incluidos los pasos que tu filtro oculta. Los identificadores de informe, combate y jugador de Warcraft Logs siempre quedan fuera del código. Tampoco viajan el nombre local, los intentos, las teclas ni los ajustes. El original se conserva. El addon no envía mensajes.

Si vuelves a importar un código compartido que ya habías importado, se conserva su historial. Una grabación propia queda separada de las copias importadas.

## Revisar un intento

Al terminar, el resumen muestra la nota, la precisión, la puntualidad, los errores, la mejor racha y la evolución del desfase. **Repetir intento** arranca desde el mismo paso. El comando `/logrot stats` termina el intento activo y muestra el último resumen disponible.

- **Ver tiempos** muestra el tiempo objetivo al ritmo elegido y el tiempo de tu lanzamiento. Para medir la mejora, repite con la misma rotación, modo, filtro, tramo, velocidad, tipo de inicio y primer paso. Solo cuentan los tiempos medidos en ambos intentos.
- **Ver errores** muestra qué habilidad se esperaba, cuál lanzaste y cuánto tiempo había pasado desde el inicio. Si corriges el error, el acierto queda en **Ver tiempos**.
- **Historial** muestra los últimos 10 intentos nuevos de cada combinación de rotación, modo, filtro básico y selección de pasos por personaje. Las selecciones personalizadas se identifican con un número. Cada parcial ocupa una plaza. Los intentos anteriores a la 0.6.3 cuentan como prácticas al 100 %. Pulsa una fecha para revisar el intento o repetirlo. Los informes anteriores de la 0.4.2 se conservan aparte, sin fecha ni nota.

La **nota sobre 100** combina un 60 % de aciertos a la primera y un 40 % de puntualidad (±0,25 s). Se redondea al entero más cercano. Verás «Sin datos» si faltan pasos evaluables o tiempos medidos. Los saltos y las omisiones reducen los aciertos a la primera. Los pasos sin evaluar y los que aún no habías alcanzado al terminar quedan fuera. Consulta el [cálculo detallado](REQUISITOS.md#rf-11).

**Recuperación de posición en desarrollo.** El motor y el informe están en pruebas. La opción sigue desactivada en la interfaz. En los intentos de prueba, **Retoma** señala la habilidad donde se reanuda la secuencia. Los pasos anteriores sin ejecutar figuran como **Omitido** o **Sin evaluar** si WoW ocultó el lanzamiento.

## Botón del minimapa

Busca el muñeco de entrenamiento con una diana roja en el pecho y una flecha turquesa a su alrededor. Por defecto aparece en la parte inferior izquierda del minimapa. Es el mismo icono que aparece en la lista de addons de WoW.

- **Clic izquierdo** abre o cierra Entrenar. Desde otro panel vuelve a Entrenar. Durante una práctica trae el intento al frente y conserva el progreso.
- **Clic derecho** permite elegir Entrenar, Rotaciones, Historial, Ajustes, Iniciar test o Cuenta atrás. Durante una práctica ofrece Volver al intento y Terminar y ver resumen. Durante la grabación permite volver al opener o detener la captura.
- **Arrastrar con el botón izquierdo** mueve el icono por el borde del minimapa. La posición se guarda por personaje.

LogRotation crea un único botón nativo, `LogRotationMinimapButton`. Si usas un agrupador que recoge botones del minimapa, busca el icono en su barra. Si solo admite lanzadores de LibDataBroker, puede que tengas que usar el botón del minimapa.

Si falta tras `/reload`, comprueba primero si está en la barra y escribe `/logrot minimap`. El comando intenta crear el botón si falta y restablece su posición si sigue en el minimapa. Si otro marco lo contiene, conserva su ubicación.

## Diseño y avisos

Abre **Ajustes** o escribe `/logrot design` fuera de un intento. Usa los deslizadores para cambiar el tamaño, la opacidad y la cantidad de iconos (1 a 5). Las casillas controlan la orientación, el inicio automático y los sonidos. La vista previa se adapta al espacio del panel. Arrastra la ventana para guardar la posición por personaje. **Restaurar diseño** conserva tus preferencias de sonido.

En los modos híbrido y cronológico, la barra se llena hasta el inicio estimado de la próxima habilidad pendiente. En secuencial se oculta. El aviso de tiempo evalúa el final del lanzamiento. Verde indica un acierto dentro del margen de ±0,25 s, amarillo indica adelanto y naranja indica retraso. Ante una habilidad incorrecta, el aviso rojo muestra cuál se esperaba.

Los sonidos de acierto y error se activan por separado y empiezan desactivados. Usan el canal de efectos de WoW. Un lanzamiento correcto fuera del margen mantiene el sonido de acierto y muestra la desviación en pantalla.

## Comandos

| Comando | Acción |
|---|---|
| `/logrot` o `/logrotation` | Abre o cierra la ventana. Cerrar detiene el intento activo. |
| `/logrot design` | Abre la vista previa de diseño y los ajustes de sonido. |
| `/logrot minimap` | Recupera el botón o indica si está agrupado. |
| `/logrot center` | Centra la ventana y guarda esa posición. |
| `/logrot test` | Empieza desde el primer paso de la selección con el modo elegido. |
| `/logrot pre` | Inicia la cuenta atrás de prepull. |
| `/logrot next` | Salta el paso actual o avanza en la vista previa. |
| `/logrot reset` | Vuelve al inicio de la selección o reinicia el intento activo. |
| `/logrot stop` | Detiene la grabación para revisarla o termina la práctica y muestra su resumen si hay pasos registrados. |
| `/logrot stats` | Abre el último informe. Si hay un intento activo, lo termina. |
| `/logrot auto` | Activa o desactiva el inicio automático. |

El addon muestra qué habilidad practicar. El jugador decide cuándo lanzarla y sobre qué objetivo. Los atajos se leen de las barras locales.

## Desarrollo y agentes de Codex

Las [instrucciones de trabajo](AGENTS.md) definen el flujo de desarrollo, las validaciones y cuándo delegar en los [siete perfiles especializados](.codex/agents): arquitectura, desarrollo Lua, Blizzard API, rendimiento, UI/UX, QA y documentación/releases. El coordinador resuelve las tareas pequeñas directamente y limita la delegación a dos subagentes simultáneos por defecto. La [selección de modelos](AGENTS.md#selección-dinámica-de-modelos) depende de la complejidad y de las opciones del cliente. Estos perfiles solo intervienen durante el desarrollo. Consulta también el [registro de cambios](CHANGELOG.md).

## Publicación en CurseForge

Copia `.env.example` a `.env` y configura `CF_API_KEY` localmente. El proyecto es 1909765 y el canal predeterminado es beta. No subas el token a GitHub.

- `bash scripts/build.sh`: genera el ZIP en `releases/`.
- `bash scripts/publish.sh --check`: comprueba el paquete y las notas sin red.
- `bash scripts/publish.sh --preflight`: consulta la API sin publicar.
- `bash scripts/publish.sh`: publica; requiere autorización previa.
