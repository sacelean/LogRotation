<a href="assets/LogRotation.png"><img src="docs/LogRotation.png" alt="Ver el icono original de LogRotation" width="72" align="right"></a>

# LogRotation

Addon para World of Warcraft Retail que permite practicar una secuencia de hechizos y comparar los tiempos de lanzamiento con los de un registro de combate.

**LogRotation 0.5.1** · Interfaz de entrenamiento para Retail. Pendiente de validación en WoW y sin publicar en CurseForge.

[Funcionalidades y hoja de ruta](ROADMAP.md) · [Requisitos y criterios de aceptación](REQUISITOS.md)

## Primera práctica

1. Desde la raíz del repositorio, ejecuta `./scripts/install-local.sh`. Elige una copia para jugar o un enlace simbólico para desarrollar.
2. Abre el addon desde el minimapa o con `/logrot`. Si todavía no hay rotaciones, pulsa **Importar rotación** fuera de combate. Pega el código LR1, dale un nombre si quieres y pulsa **Importar**. El [importador web](REQUISITOS.md#rf-12) sigue previsto para la 0.8.0.
3. En **Entrenar**, revisa las habilidades y elige el modo. Para practicar en el muñeco, prueba **Híbrido**. La secuencia espera a que aciertes y mide tu desfase desde el primer acierto.
4. Pulsa **Empezar práctica**. Durante el intento puedes **Saltar** o **Terminar**. El menú **...** permite reiniciar o salir del entrenamiento.

**JEFE** aparece en dorado y **ADD** en azul, con el borde del icono a juego. El icono más grande y con el borde más grueso corresponde al paso actual. La etiqueta indica el objetivo de la rotación importada. Si el registro no lo especifica, queda en blanco.

Una línea entre dos habilidades consecutivas anticipa un cambio de objetivo. La línea azul indica que vas a pasar al add y la dorada, que vuelves al jefe. Al llegar al paso verás **CAMBIA AL ADD** o **CAMBIA AL JEFE** entre Saltar y Terminar, incluso con un solo icono visible. Solo se comparan los pasos consecutivos del filtro elegido.

**Opciones de práctica** despliega los filtros, el paso inicial y la cuenta atrás opcional de 3, 5 o 10 segundos. Por defecto, la práctica manual comienza al pulsar el botón. El inicio automático al entrar en combate se configura en **Ajustes** y requiere que coincida tu especialización.

**Cuenta atrás en el muñeco.** Selecciona un muñeco de entrenamiento, elige 3, 5 o 10 segundos en **Opciones de práctica → Inicio** y pulsa **Empezar práctica**. Verás los números en grande sobre el panel. Solo tú los ves. El aviso usa el mismo reloj del test y no envía un pull al grupo. Si la rotación empieza antes de la duración elegida, verás los números durante los últimos segundos antes del cero.

El aviso grande requiere un muñeco reconocido. No aparece al iniciar automáticamente en combate, contra un jefe o si WoW oculta el objetivo. Cambiar de objetivo o empezar un encuentro retira el aviso y mantiene el intento.

## Gestionar rotaciones

Pulsa **Cambiar** o abre **Rotaciones**. Elige un nombre para volver a Entrenar con esa secuencia. El menú **...** de cada fila permite renombrar o borrar con confirmación. Si entras en combate con una importación a medias, vuelve a **Importar rotación** al terminar para recuperar el borrador durante la misma sesión.

## Revisar un intento

Al terminar, el resumen muestra la nota, la precisión, la puntualidad, los errores, la mejor racha y la evolución del desfase. **Repetir intento** arranca desde el mismo paso. El comando `/logrot stats` termina el intento activo y muestra el último resumen disponible.

- **Ver tiempos** compara tus lanzamientos con el registro y con el intento anterior compatible. Para medir la mejora, repite con la misma rotación, modo, filtro, tipo de inicio y primer paso. Solo cuentan los tiempos medidos en ambos intentos.
- **Ver errores** muestra qué habilidad se esperaba, cuál lanzaste y cuánto tiempo había pasado desde el inicio. Si corriges el error, el acierto queda en **Ver tiempos**.
- **Historial** muestra los últimos 10 intentos nuevos de cada combinación de rotación, modo y filtro por personaje. Pulsa una fecha para revisar el intento o repetirlo. Los informes anteriores de la 0.4.2 se conservan aparte, sin fecha ni nota.

La **nota sobre 100** combina un 60 % de aciertos a la primera y un 40 % de puntualidad (±0,25 s). Se redondea al entero más cercano. Verás «Sin datos» si faltan pasos evaluables o tiempos medidos. Los saltos y las omisiones reducen los aciertos a la primera. Los pasos sin evaluar y los que aún no habías alcanzado al terminar quedan fuera. Consulta el [cálculo detallado](REQUISITOS.md#rf-11).

## Botón del minimapa

Busca el muñeco de entrenamiento con una diana roja en el pecho y una flecha turquesa a su alrededor. Por defecto aparece en la parte inferior izquierda del minimapa. Es el mismo icono que aparece en la lista de addons de WoW.

- **Clic izquierdo** abre o cierra Entrenar. Desde otro panel vuelve a Entrenar. Durante una práctica trae el intento al frente y conserva el progreso.
- **Clic derecho** permite elegir Entrenar, Rotaciones, Historial, Ajustes, Iniciar test o Cuenta atrás. Durante una práctica ofrece Volver al intento y Terminar y ver resumen.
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
| `/logrot stop` | Termina la práctica y muestra el resumen si hay pasos registrados. |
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
