# LogRotation · Funcionalidades y hoja de ruta

[Inicio](README.md) · [Documento de requisitos](REQUISITOS.md)

La **0.7.0** incorpora filtros avanzados, atajos de macros y barras de terceros. Esta rama también incluye la cuenta de banda. El motor de recuperación está en pruebas y el selector sigue pendiente. Sin publicar. Las casillas marcadas indican funciones presentes en el código. Las casillas abiertas describen trabajo propuesto. La validación en el cliente de WoW se registra por separado.

## Propuesta de desarrollo

| Versión | Objetivo | Resultado esperado |
|---|---|---|
| 0.4.0 | Interfaz y avisos | Ver con claridad qué lanzar, cuándo hacerlo y si se ha acertado. |
| 0.4.1 y 0.4.2 | Minimapa | Abrir los paneles y gestionar el intento desde un botón móvil. |
| 0.5.0 | Evaluación e historial | Identificar errores y medir la mejora entre intentos. |
| 0.5.1 | Interfaz por tareas | Preparar, entrenar y revisar los resultados en vistas separadas. |
| 0.5.2 | Preparación antes del intento | Dar 3 segundos al pulsar Empezar práctica en el muñeco. |
| 0.6.0 | Grabación | Grabar, revisar y practicar un opener propio. |
| 0.6.1 | Intercambio | Compartir una grabación o una rotación importada sin identificadores de Warcraft Logs. |
| 0.6.2 | Tramos y bucles | Repetir una apertura o un intervalo con un resultado por vuelta. |
| 0.6.3 | Ritmo y errores | Cambiar la velocidad, pausar y reiniciar si se lanza una habilidad incorrecta. |
| 0.6.4 | Recuperación de la posición | Retomar la secuencia tras omitir habilidades en Híbrido y Secuencial. |
| 0.6.x | Entrenamiento avanzado | Sincronizar el inicio y seleccionar fases con marcas. |
| 0.7.0 | Atajos y filtros avanzados | Adaptar la práctica a las barras, macros y habilidades de cada jugador. |
| 0.8.0 | Importador web | Convertir un informe de Warcraft Logs en un código para el addon. |
| 0.9.0 | Edición y organización | Duplicar y editar rotaciones, organizar perfiles y comprimir códigos. |
| 1.0.0 | Estabilización y publicación | Validar el flujo completo y publicar en CurseForge. |

La prioridad inicial es que el jugador pueda interpretar el desfase y comparar sus intentos. Las versiones indican el orden propuesto y pueden cambiar según las pruebas en WoW.

## Implementado en 0.3.0

- [x] [Importar y validar códigos LR1](REQUISITOS.md#rf-01) fuera de combate.
- [x] [Guardar varias rotaciones por personaje](REQUISITOS.md#rf-02), seleccionarlas, nombrarlas y borrarlas.
- [x] [Mostrar la habilidad actual y las dos siguientes](REQUISITOS.md#rf-03) en una ventana compacta y móvil.
- [x] [Mostrar las teclas de Blizzard, ElvUI, Bartender4 y Dominos](REQUISITOS.md#rf-04) cuando se detectan.
- [x] [Practicar con un muñeco y avanzar en combate](REQUISITOS.md#rf-05) en modo secuencial, cronológico o híbrido.
- [x] [Iniciar al entrar en combate](REQUISITOS.md#rf-06), reiniciar, saltar pasos y terminar el intento.
- [x] Usar una cuenta atrás local de 3, 5 o 10 segundos y admitir tiempos de prepull.
- [x] [Filtrar por grupos](REQUISITOS.md#rf-07) de rotación, utilidades y objetos.
- [x] [Ver el desfase en directo](REQUISITOS.md#rf-08) y el resumen de aciertos, saltos y omisiones.
- [x] [Comparar con el intento anterior compatible](REQUISITOS.md#rf-09) y revisar el detalle por habilidad.
- [x] [Instalar, actualizar y desinstalar localmente](REQUISITOS.md#rf-15) por copia o enlace.

## Funciones parciales

| Área | Disponible hoy | Falta | Versión propuesta |
|---|---|---|---|
| Recuperación | Motor e informe en pruebas | Criterio de búsqueda y selector de práctica | 0.6.4 |
| Perfiles | Selección manual y comprobación de especialización | Selección automática por especialización y encuentro | 0.9.0 |

## Seguimiento por versión

### 0.4.0 · Interfaz y avisos

- [x] [Personalizar](REQUISITOS.md#rf-03) tamaño, transparencia, orientación y número de iconos. Guardar la posición.
- [x] [Indicar](REQUISITOS.md#rf-10) acierto, habilidad incorrecta, adelanto y retraso mediante texto y color.
- [x] Mostrar una barra de progreso hasta el siguiente lanzamiento.
- [x] Permitir sonidos opcionales e independientes de acierto y error.

**Validación pendiente en WoW** · Comprobar la legibilidad a distintas escalas de interfaz, el arrastre tras recargar, el volumen de los avisos y la detección de habilidades incorrectas en el muñeco.

### 0.4.1 y 0.4.2 · Botón del minimapa

- [x] [Abrir paneles y gestionar la práctica](REQUISITOS.md#rf-16) con un menú que cambia durante el intento.
- [x] Guardar la posición del botón por personaje y restablecerla con `/logrot minimap`.
- [x] Mostrar el icono de LogRotation en el minimapa y en la lista de addons de WoW.

### 0.5.0 · Evaluación e historial

- [x] [Registrar errores](REQUISITOS.md#rf-09) con la habilidad esperada, la ejecutada y el tiempo desde el inicio del intento.
- [x] [Calcular](REQUISITOS.md#rf-11) precisión, puntualidad, racha, mejora y nota sobre 100 con pesos del 60 % y el 40 % para precisión y puntualidad.
- [x] Consultar y repetir los últimos 10 intentos nuevos por rotación, modo y filtro. Conservar los informes de la 0.4.2 aparte.
- [x] Distinguir resultados parciales, completos y pasos que WoW no permita evaluar.

**Validación pendiente en WoW** · Probar los tres modos en el muñeco, el prepull y el inicio automático. Revisar la lectura de las pestañas a distintas escalas, los lanzamientos ocultos en combate y la conservación del historial al actualizar y usar `/reload`.

### 0.5.1 · Interfaz por tareas

- [x] [Entrenar](REQUISITOS.md#rf-03) con vista previa, selector de modo, opciones plegables e inicio destacado.
- [x] Rotaciones paginadas, importación independiente, renombrado y borrado con confirmación.
- [x] Ajustes con deslizadores, casillas y vista previa. Acceso directo desde el minimapa.
- [x] Recuperar el botón del minimapa con `/logrot minimap` aunque no se haya creado al iniciar.
- [x] Restaurar el botón nativo de la 0.4.1 y respetar su anclaje si un agrupador lo mueve a su barra.
- [x] Distinguir JEFE en dorado y ADD en azul con etiquetas y bordes por habilidad en las vistas previas y durante la práctica.
- [x] Anticipar los cambios directos entre JEFE y ADD con un separador y avisar al llegar al paso.
- [x] Mostrar una cuenta atrás grande y privada con la duración elegida al practicar manualmente con un muñeco reconocido.
- [x] Controles de combate reducidos, resumen al terminar, tiempos y errores por separado e historial por fecha.

**Validación pendiente en WoW** · Probar el cambio de vista al entrar en combate, los menús, el teclado y el arrastre a distintas escalas. Revisar la lectura de JEFE y ADD al cambiar de objetivo y la cuenta atrás con un muñeco seleccionado. Investigar la desaparición del botón tras `/reload` comparando el arranque con y sin agrupador antes de usar `/logrot minimap`.

### 0.5.2 · Preparación del jugador

- [x] [Cuenta atrás de 3 segundos](REQUISITOS.md#rf-06) al pulsar **Empezar práctica** con un muñeco reconocido. La evaluación comienza al terminar la preparación.
- [x] Mantener el inicio inmediato y el prepull medido de 3, 5 o 10 segundos sin duplicar la cuenta.

**Validación pendiente en WoW** · Probar los tres modos, la cancelación y el cambio de objetivo antes del cero. Confirmar que no hay preparación en jefes ni en inicios automáticos.

### 0.6.0 · Grabación de openers

- [x] [Grabar un opener propio](REQUISITOS.md#rf-17) en el muñeco sin depender de Warcraft Logs. Revisar las habilidades y sus tiempos antes de guardarlo.
- [x] Usar la grabación como referencia para practicar, ver el adelanto o retraso de cada lanzamiento y comparar intentos.
- [x] Exigir envío y éxito del mismo lanzamiento, advertir de acciones omitidas y proteger las rotaciones existentes.

**Validación pendiente en WoW** · Probar con muñeco, habilidades repetidas, instantáneas y canalizadas, cancelación, cambio de especialización, salida de combate, guardado y comparación tras `/reload`.

### 0.6.1 · Intercambio de rotaciones

- [x] [Exportar una rotación](REQUISITOS.md#rf-14) importada o grabada en un código LR1. Omitir siempre los identificadores de Warcraft Logs y los datos personales.
- [x] Simular dos personajes con un [opener grabado](REQUISITOS.md#rf-17), atajos propios e historiales independientes.

**Validación pendiente en WoW** · Probar la copia e importación real entre dos personajes, incluidos códigos largos y la recarga de la interfaz.

### 0.6.2 · Tramos y bucles

- [x] [Practicar el opener](REQUISITOS.md#rf-13) con prepull y los primeros 30, 60 o 90 segundos desde el cero del combate.
- [x] Elegir un tramo en segundos, aplicarlo a la vista previa y repetirlo en el muñeco con la preparación elegida en cada vuelta.
- [x] Guardar un resultado por vuelta, comparar tramos compatibles y recuperar el intervalo del historial.

**Validación pendiente en WoW** · Probar los tres modos en un muñeco, las cuentas consecutivas, la salida de combate, la cancelación y el historial tras recargar.

### 0.6.3 · Ritmo y errores

- [x] [Ajustar la velocidad](REQUISITOS.md#rf-13) entre cinco ritmos y comparar intentos del mismo ritmo.
- [x] Pausar y reanudar durante la preparación, el prepull o la práctica manual.
- [x] Reiniciar opcionalmente al lanzar una habilidad incorrecta, conservar el parcial y repetir la preparación.

**Validación pendiente en WoW** · Revisar el ritmo de las tarjetas y la barra, las pausas, el reinicio en bucle, el historial y el inicio automático en combate.

### 0.6.4 · Recuperación de la posición

- [ ] Habilitar el selector de recuperación y definir su relación con el reinicio por error.
- [x] [Retomar la rotación en el motor de práctica](REQUISITOS.md#rf-05) en prácticas manuales de Híbrido y Secuencial ante una coincidencia inequívoca dentro del tramo.
- [x] Mantener el reloj y mostrar las omisiones y el paso recuperado en el informe. Los pasos ocultos por WoW siguen fuera de la nota.

**Validación pendiente en WoW** · Probar habilidades repetidas, cambios de objetivo, tramos en bucle y lanzamientos ocultos en el muñeco. Confirmar que el inicio automático conserva el comportamiento anterior.

### Cuenta de banda · serie 0.6 en desarrollo

- [x] [Sincronizar el prepull](REQUISITOS.md#rf-06) con la cuenta nativa de WoW al activar la opción en Ajustes.
- [x] Mantener el cero al entrar en combate y respetar las cancelaciones, los reinicios, la práctica manual y las grabaciones.
- [x] Separar los intentos de banda en las comparaciones de tiempos y permitir repetirlos localmente.

**Validación pendiente en WoW** · Probar los tres modos en banda, incluidas las cuentas canceladas, sustituidas o interrumpidas por el inicio del encuentro. Revisar la interfaz y el historial tras recargar.

### Entrenamiento avanzado pendiente · serie 0.6

- [ ] Seleccionar una fase del jefe por su nombre cuando haya marcas de fase.

### 0.7.0 · Atajos y filtros avanzados

- [x] [Detectar teclas](REQUISITOS.md#rf-04) de hechizos y macros de un solo lanzamiento en Blizzard, ElvUI, Bartender4 y Dominos.
- [x] Actualizar los atajos fuera de combate y descartar macros ambiguas y teclas redirigidas a otros botones.
- [x] [Incluir o excluir habilidades por ID](REQUISITOS.md#rf-07) y clasificar defensivos, interrupciones, pociones y abalorios por rotación.
- [x] Recuperar selecciones anteriores, restaurar todos los pasos y guardar diez intentos por selección, filtro básico, modo y rotación.

**Validación pendiente en WoW** · Probar las cuatro barras por separado con teclas y ratón. Comprobar cambios de página, edición de macros, entrada y salida de combate y recarga. Verificar filtros en el muñeco y recuperar el historial de cada selección.

### 0.8.0 · Importador web en desarrollo

- [x] [Interpretar una URL de Warcraft Logs](REQUISITOS.md#rf-12) y seleccionar jefe, pull, jugador y especialización.
- [x] Consultar metadatos y lanzamientos paginados mediante un lector con token de acceso. Pruebas con respuestas simuladas.
- [x] Conectar la web a la API pública mediante un servidor Node.js con credenciales de aplicación. Mantener el ejemplo sin conexión.
- [x] Elegir el combate completo o un intervalo, filtrar habilidades y previsualizar la secuencia.
- [x] Copiar un LR1 compatible sin identificadores de origen y consultar el combate original mediante un enlace separado.
- [x] Preparar el [Worker de ChatGPT Sites](README.md#preparar-chatgpt-sites) con la misma lógica de importación que Node.js y sin almacenamiento persistente.
- [x] Registrar LogRotation y desplegarlo en ChatGPT Sites con acceso exclusivo del propietario.
- [x] Probar el ejemplo en la vista previa del navegador y verificar que el LR1 copiado coincide con el generado.
- [ ] Configurar los dos secretos de Warcraft Logs y volver a desplegar en privado.
- [ ] Verificar los resultados con informes reales, portapapeles y cliente de WoW.

### 0.9.0 · Edición y organización

- [ ] Duplicar y editar rotaciones.
- [ ] Mostrar jefe, dificultad, jugador y fecha. Organizar por clase y especialización.
- [ ] [Seleccionar perfiles automáticamente](REQUISITOS.md#rf-02) según especialización y encuentro.
- [ ] Comprimir los códigos y conservar la lectura de LR1.

### 1.0.0 · Estabilización y publicación

- [ ] [Probar el flujo completo](REQUISITOS.md#rf-15) en WoW Retail, incluida la actualización desde versiones anteriores.
- [ ] Revisar compatibilidad, rendimiento, errores de Lua y restricciones en combate.
- [ ] Verificar el paquete de distribución y publicar la versión estable en CurseForge.
