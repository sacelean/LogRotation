# LogRotation

Addon para World of Warcraft Retail que permite practicar una secuencia de hechizos y comparar los tiempos de lanzamiento con los de un registro de combate.

**Versión 0.3.0** · [Funcionalidades y hoja de ruta](ROADMAP.md) · [Requisitos y criterios de aceptación](REQUISITOS.md)

## Primera práctica

1. Desde la raíz del repositorio, ejecuta `./scripts/install-local.sh`. Elige una copia para jugar o un enlace simbólico para desarrollar.
2. En WoW, fuera de combate, abre `/logrot`, pega un código LR1 y pulsa **Importar**. El nombre es opcional. El [importador web](REQUISITOS.md#rf-12) está previsto para la versión 0.8.0.
3. Para practicar con un muñeco, selecciona **Híbrido** y escribe `/logrot test`. El primer acierto sincroniza el reloj con el registro.
4. Pulsa **Terminar** y después **Repetir intento**. El informe compara los pasos medidos en ambos intentos. Un desfase negativo indica adelanto y uno positivo indica retraso.

Si prefieres iniciar cada intento manualmente, desactiva **Auto**. Con el inicio automático activo, la rotación seleccionada arranca al entrar en combate si coincide con tu especialización.

## Comandos

| Comando | Acción |
|---|---|
| `/logrot` o `/logrotation` | Abre o cierra la ventana. Cerrar detiene el intento activo. |
| `/logrot test` | Empieza desde el primer paso con el modo seleccionado. |
| `/logrot pre` | Inicia la cuenta atrás de prepull. |
| `/logrot next` | Salta el paso actual o avanza en la vista previa. |
| `/logrot reset` | Vuelve al primer paso. |
| `/logrot stop` | Termina la práctica y muestra el resumen si hay pasos registrados. |
| `/logrot stats` | Abre el último informe. Si hay un intento activo, lo termina. |
| `/logrot auto` | Activa o desactiva el inicio automático. |

El addon muestra qué habilidad practicar. El jugador decide cuándo lanzarla y sobre qué objetivo. Los atajos se leen de las barras locales.
