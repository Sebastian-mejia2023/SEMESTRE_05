---
id: F-04
titulo: Revisar los bloques sugeridos
version: 0.3.1
fecha: 2026-12-02
estado: implementada
autores: [Juan Felipe Castro Reyes]
requisitos: [RF-06, RF-07, RF-08, RF-09, RF-10, RF-15, RNF-03]
depende_de: [F-03]
---

# F-04 · Revisar los bloques sugeridos

## Objetivo

En el paso 2, el administrador recibe un formulario de inscripción, un cronograma y unas tareas sugeridas a partir de eventos similares de su organización, y decide qué hace con cada bloque.

## Flujo principal

1. Al abrir el paso 2, el sistema busca los eventos de la organización similares al nuevo.
2. El sistema muestra tres bloques: formulario de inscripción, cronograma de actividades y tareas con responsables, y para cada uno indica de qué eventos salió.
3. Por cada bloque, el administrador elige "Aceptar", "Editar" o "Rechazar".
4. El sistema guarda la decisión de cada bloque.
5. Cuando los tres bloques tienen decisión, el administrador elige "Siguiente" y el sistema abre el paso 3 (F-05).

## Flujos alternos

- **A1 · Sin eventos similares:** si la organización no tiene eventos similares, el sistema muestra la configuración típica de la categoría y el aviso "Tu organización no tiene eventos similares; esta es la configuración típica de la categoría <tipo>".
- **A2 · Editar:** el administrador agrega, cambia o quita campos del formulario, actividades del cronograma o tareas, y elige "Guardar cambios"; el bloque queda como editado.
- **A3 · Rechazar:** el bloque queda vacío y marcado como rechazado.
- **A4 · Cambiar de decisión:** antes de confirmar el evento (F-06), el administrador puede cambiar la decisión de un bloque; vale la última.

## Reglas

- Las sugerencias solo usan eventos de la organización del usuario con sesión.
- Un evento anterior cuenta como origen de un bloque solo si guardó sus bloques sugeridos y no rechazó ese bloque. Un evento confirmado sin bloques guardados no se usa.
- Cada bloque sale del evento similar más reciente que lo usó; si ninguno lo usó, de la configuración típica; si tampoco hay, queda en blanco. Así un mismo evento puede mezclar bloques de eventos similares y de la configuración típica: cada bloque dice de cuál salió.
- El aviso de configuración típica (A1) aparece cuando ningún bloque salió de un evento similar.
- Un evento es similar si tiene el mismo tipo y la misma modalidad que el nuevo. El tamaño estimado no cuenta.
- Si el administrador vuelve al paso 1 y cambia el tipo o la modalidad, las sugerencias se arman de nuevo y se descartan las decisiones anteriores.
- Cada bloque sugerido se guarda con decisión pendiente antes de mostrarse; la decisión del administrador lo actualiza.
- Se conserva lo que sugirió el sistema y, aparte, el contenido que quedó tras editarlo.
- No se avanza al paso 3 sin una decisión en los tres bloques.
- Los bloques aparecen en menos de 10 segundos después de abrir el paso 2 (RNF-03).

## Estados

- **Cargando:** "Buscando eventos similares…".
- **Vacío:** si tampoco hay configuración típica para la categoría, "No hay sugerencias para este tipo de evento. Llena los bloques a mano." y los tres bloques en blanco.
- **Error:** "No se pudieron generar las sugerencias" y la opción de reintentar.
- **Guardando una decisión:** mientras se guarda, no se puede decidir otro bloque; si se elige "Siguiente", "Espera a que se guarde la decisión".
- **Error al guardar una decisión:** "No se pudo guardar la decisión. Inténtalo de nuevo" y ese bloque vuelve a como estaba.

## Datos

- Bloque sugerido: tipo de bloque (formulario, cronograma o tareas), contenido sugerido, eventos de origen, decisión (pendiente, aceptado, editado o rechazado), contenido final (lo sugerido si se aceptó, lo escrito si se editó, vacío si se rechazó).
- Formulario: campos con su nombre y si son obligatorios.
- Cronograma: actividades con su día y hora relativos al evento.
- Tareas: nombre, responsable y días antes del evento en que vence.

## Criterios de aceptación

- **CA-1** Dado que la organización tiene 2 congresos presenciales, cuando el administrador describe un congreso presencial y llega al paso 2, entonces ve los tres bloques y, en cada uno, cuáles de esos 2 congresos lo usaron (un congreso que rechazó un bloque no cuenta como su origen).
- **CA-2** Dado que la organización no tiene ferias, cuando el administrador describe una feria, entonces ve la configuración típica de una feria y el aviso de que no hay eventos similares.
- **CA-3** Dado el bloque de cronograma, cuando el administrador elige "Rechazar", entonces el bloque queda vacío y marcado como rechazado.
- **CA-4** Dado el bloque de formulario, cuando el administrador agrega un campo y elige "Guardar cambios", entonces el bloque queda marcado como editado y muestra el campo nuevo.
- **CA-5** Dado que solo dos bloques tienen decisión, cuando el administrador intenta avanzar, entonces ve "Decide qué haces con los tres bloques" y sigue en el paso 2.
- **CA-6** Dado que el administrador aceptó, editó y rechazó un bloque cada uno, cuando consulta el evento después (F-07), entonces ve esas tres decisiones.
- **CA-7** Dado el paso 1 completo, cuando el administrador abre el paso 2 con conexión, entonces los tres bloques aparecen en menos de 10 segundos.
- **CA-8** Dado que no hay conexión, cuando se abre el paso 2, entonces el administrador ve "No se pudieron generar las sugerencias" y puede reintentar.
- **CA-9** Dado un tipo de evento sin eventos similares ni configuración típica, cuando se abre el paso 2, entonces el administrador ve "No hay sugerencias para este tipo de evento. Llena los bloques a mano." y los tres bloques en blanco.
- **CA-10** Dado que el administrador volvió al paso 1 y cambió el tipo o la modalidad, cuando vuelve al paso 2, entonces las sugerencias se arman de nuevo.
- **CA-11** Dado que no se puede guardar una decisión, cuando el administrador acepta un bloque, entonces ve "No se pudo guardar la decisión. Inténtalo de nuevo" y el bloque sigue como estaba.

## Fuera de alcance

- Combinar a mano bloques de eventos distintos.
- Calificar la calidad de una sugerencia.

## Preguntas abiertas

- ¿Cuál es la estructura mínima de campos del formulario de inscripción? (viene del PRD)
- ¿Cómo se pondera una edición parcial frente a aceptar el bloque intacto? (viene del PRD)
- ¿Cómo llegan el día, la hora, el responsable y el plazo de cada actividad y tarea desde el evento similar hasta la confirmación (F-06)? Hoy los bloques guardan solo el texto de cada elemento.

## Historial

- 0.3.1 · 2026-12-02 · Tras la crítica: A1 se llama "Sin eventos similares", CA-1 aclara el origen de cada bloque, se agrega el error al guardar una decisión, el contenido final queda definido y se agregan CA-9 (vacío), CA-10 (regenerar) y CA-11 (error al guardar). CA-7 (RNF-03) se comprueba a mano. Se precisan las reglas de origen y del aviso típico, el estado mientras se guarda una decisión y el texto del estado vacío. El aviso típico dice "de la categoría <tipo>" para no fallar con el género ("de un feria").
- 0.3.0 · 2026-12-02 · Implementada con la base de datos real. Se aclara que el tamaño no cuenta para la similitud y que cambiar el tipo o la modalidad regenera las sugerencias; se agrega la pregunta sobre los datos de actividades y tareas.
- 0.2.0 · 2026-11-06 · Cita RF-15 (antes RNF-06), por requisitos 0.2.0.
- 0.1.0 · 2026-11-06 · Primera versión.
