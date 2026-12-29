<a href="assets/LogRotation.png"><img src="docs/LogRotation.png" alt="Ver el icono original de LogRotation" width="72" align="right"></a>

# LogRotation

Addon para World of Warcraft Retail que permite practicar una secuencia de hechizos y comparar los tiempos de lanzamiento con los de un registro de combate o de tu propio opener.

**LogRotation 0.6.1** · Grabación e intercambio de rotaciones para Retail. Pendiente de validación en WoW y sin publicar en CurseForge.

[Funcionalidades y hoja de ruta](ROADMAP.md) · [Requisitos y criterios de aceptación](REQUISITOS.md)

## Primera práctica

1. Desde la raíz del repositorio, ejecuta `./scripts/install-local.sh`. Elige una copia para jugar o un enlace simbólico para desarrollar.
2. Abre el addon desde el minimapa o con `/logrot`. Fuera de combate, puedes [grabar un opener](#grabar-tu-opener) o pulsar **Importar rotación**. Pega el código LR1, dale un nombre si quieres y pulsa **Importar**. El [importador web](REQUISITOS.md#rf-12) sigue previsto para la 0.8.0.
3. En **Entrenar**, revisa las habilidades y elige el modo. Para practicar en el muñeco, prueba **Híbrido**. La secuencia espera a que aciertes y mide tu desfase desde el primer acierto.
4. Pulsa **Empezar práctica**. Durante el intento puedes **Saltar** o **Terminar**. El menú **...** permite reiniciar o salir del entrenamiento.

**JEFE** aparece en dorado y **ADD** en azul, con el borde del icono a juego. El icono más grande y con el borde más grueso corresponde al paso actual. La etiqueta indica el objetivo de la rotación importada. Si el registro no lo especifica, queda en blanco.

Una línea entre dos habilidades consecutivas anticipa un cambio de objetivo. La línea azul indica que vas a pasar al add y la dorada, que vuelves al jefe. Al llegar al paso verás **CAMBIA AL ADD** o **CAMBIA AL JEFE** entre Saltar y Terminar, incluso con un solo icono visible. Solo se comparan los pasos consecutivos del filtro elegido.

### Cuenta atrás en el muñeco

Selecciona un muñeco de entrenamiento y pulsa **Empezar práctica**. Por defecto verás **3, 2, 1** en grande sobre el panel. Solo tú ves el aviso. El addon no envía mensajes al grupo.

En **Opciones de práctica** puedes cambiar el filtro de habilidades y el paso inicial. El menú **Inicio** ofrece estas opciones.

- **Preparación (3 s)** te da tiempo para colocarte. Los lanzamientos durante la cuenta se ignoran. Al terminar, Híbrido y Secuencial esperan tu primer acierto para sincronizar el reloj. Cronológico arranca en el paso elegido. Si cambias de objetivo o empieza un encuentro durante la preparación, se cancela sin guardar un intento.
- **Sin cuenta atrás** empieza al pulsar el botón.
- **Prepull 3 s, 5 s o 10 s** mide también el primer lanzamiento respecto al cero programado. Sustituye la preparación. Si la rotación empieza antes, puedes lanzar esas habilidades y verás los números en los últimos segundos. Cambiar de objetivo retira el aviso y mantiene el intento.

La preparación y los números grandes solo aparecen con un muñeco reconocido. Contra un jefe, sin objetivo o si WoW oculta su identidad, el inicio predeterminado es inmediato. El inicio automático en combate se configura en **Ajustes**, requiere la especialización de la rotación y nunca añade la preparación.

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

- **Ver tiempos** compara tus lanzamientos con el registro y con el intento anterior compatible. Para medir la mejora, repite con la misma rotación, modo, filtro, tipo de inicio y primer paso. Solo cuentan los tiempos medidos en ambos intentos.
- **Ver errores** muestra qué habilidad se esperaba, cuál lanzaste y cuánto tiempo había pasado desde el inicio. Si corriges el error, el acierto queda en **Ver tiempos**.
- **Historial** muestra los últimos 10 intentos nuevos de cada combinación de rotación, modo y filtro por personaje. Pulsa una fecha para revisar el intento o repetirlo. Los informes anteriores de la 0.4.2 se conservan aparte, sin fecha ni nota.

La **nota sobre 100** combina un 60 % de aciertos a la primera y un 40 % de puntualidad (±0,25 s). Se redondea al entero más cercano. Verás «Sin datos» si faltan pasos evaluables o tiempos medidos. Los saltos y las omisiones reducen los aciertos a la primera. Los pasos sin evaluar y los que aún no habías alcanzado al terminar quedan fuera. Consulta el [cálculo detallado](REQUISITOS.md#rf-11).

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
| `/logrot test` | Empieza desde el primer paso con el modo seleccionado. |
| `/logrot pre` | Inicia la cuenta atrás de prepull. |
| `/logrot next` | Salta el paso actual o avanza en la vista previa. |
| `/logrot reset` | Vuelve al primer paso. |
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
