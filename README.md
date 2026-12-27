<a href="assets/LogRotation.png"><img src="docs/LogRotation.png" alt="Ver el icono original de LogRotation" width="72" align="right"></a>

# LogRotation

Addon para World of Warcraft Retail que permite practicar una secuencia de hechizos y comparar los tiempos de lanzamiento con los de un registro de combate.

**Versión del TOC 0.4.2** · Evaluación e historial del hito 0.5.0 en desarrollo, sin publicar.

[Funcionalidades y hoja de ruta](ROADMAP.md) · [Requisitos y criterios de aceptación](REQUISITOS.md)

## Primera práctica

1. Desde la raíz del repositorio, ejecuta `./scripts/install-local.sh`. Elige una copia para jugar o un enlace simbólico para desarrollar.
2. En WoW, fuera de combate, abre `/logrot`, pega un código LR1 y pulsa **Importar**. El nombre es opcional. El [importador web](REQUISITOS.md#rf-12) está previsto para la versión 0.8.0.
3. Para practicar con un muñeco, selecciona **Híbrido** y escribe `/logrot test`. El primer acierto sincroniza el reloj con el registro.
4. Pulsa **Terminar** y después **Repetir intento**. El informe compara los pasos medidos en ambos intentos. Un desfase negativo indica adelanto y uno positivo indica retraso.

Si prefieres iniciar cada intento manualmente, desactiva **Auto**. Con el inicio automático activo, la rotación seleccionada arranca al entrar en combate si coincide con tu especialización.

## Revisar un intento

Abre **Comparar intentos** o escribe `/logrot stats`. Si estás practicando, el comando termina el intento. El informe tiene tres pestañas.

- **Pasos** compara tus tiempos con el registro y con el intento anterior compatible. Para medir la mejora, repite con la misma rotación, modo, filtro, tipo de inicio y primer paso. Solo cuentan los tiempos medidos en ambos intentos.
- **Errores** muestra qué habilidad se esperaba, cuál lanzaste y cuánto tiempo había pasado desde el inicio del intento. Si corriges el error, el acierto queda en **Pasos**.
- **Historial** muestra los últimos 10 intentos nuevos de cada combinación de rotación, modo y filtro por personaje. Pulsa una fecha para revisar el intento o repetirlo. Los informes anteriores de la 0.4.2 se conservan aparte, sin fecha ni nota.

La **nota sobre 100** combina un 60 % de aciertos a la primera y un 40 % de puntualidad (±0,25 s). Se redondea al entero más cercano. Verás «Sin datos» si faltan pasos evaluables o tiempos medidos. Los saltos y las omisiones reducen los aciertos a la primera. Los pasos sin evaluar y los que aún no habías alcanzado al terminar quedan fuera. Consulta el [cálculo detallado](REQUISITOS.md#rf-11).

## Botón del minimapa

Busca el muñeco de entrenamiento con una diana roja en el pecho y una flecha turquesa a su alrededor. Por defecto aparece en la parte inferior izquierda del minimapa. Es el mismo icono que aparece en la lista de addons de WoW.

- **Clic izquierdo** abre o cierra Rotaciones. Desde otro panel vuelve a Rotaciones. Durante una práctica trae el intento al frente y conserva el progreso.
- **Clic derecho** permite elegir Rotaciones, Diseño y avisos, Comparar intentos, Iniciar test o Cuenta atrás. Durante una práctica ofrece Volver al intento y Terminar y ver resumen.
- **Arrastrar con el botón izquierdo** mueve el icono por el borde del minimapa. La posición se guarda por personaje.

## Diseño y avisos

Abre **Diseño y avisos** o escribe `/logrot design` fuera de un intento. Pulsa cada ajuste para recorrer las opciones y ver el resultado. Puedes mostrar de uno a cinco iconos, cambiar su tamaño, alternar entre horizontal y vertical y ajustar la opacidad. Arrastra la ventana para guardar la posición por personaje. **Restaurar diseño** conserva tus preferencias de sonido.

En los modos híbrido y cronológico, la barra se llena hasta el inicio estimado de la próxima habilidad pendiente. En secuencial se oculta. El aviso de tiempo evalúa el final del lanzamiento. Verde indica un acierto dentro del margen de ±0,25 s, amarillo indica adelanto y naranja indica retraso. Ante una habilidad incorrecta, el aviso rojo muestra cuál se esperaba.

Los sonidos de acierto y error se activan por separado y empiezan desactivados. Usan el canal de efectos de WoW. Un lanzamiento correcto fuera del margen mantiene el sonido de acierto y muestra la desviación en pantalla.

## Comandos

| Comando | Acción |
|---|---|
| `/logrot` o `/logrotation` | Abre o cierra la ventana. Cerrar detiene el intento activo. |
| `/logrot design` | Abre la vista previa de diseño y los ajustes de sonido. |
| `/logrot minimap` | Restaura la posición inicial del botón del minimapa. |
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
