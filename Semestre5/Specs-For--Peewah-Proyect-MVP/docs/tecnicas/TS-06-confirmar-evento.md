---
id: TS-06
titulo: Confirmar y guardar el evento
version: 0.2.0
fecha: 2026-12-02
estado: implementada
funcional: F-06 0.2.0
---

# TS-06 · Confirmar y guardar el evento

## Resumen

`ConfirmEventScreen._confirmEvent` deja de ser simulada. `EventsService.confirmEvent` copia el formulario, el cronograma y las tareas del evento a `form_fields`, `activities` y `tasks`, y pasa `events.status` a `configured`. Desde ahí el evento aparece en la lista (F-02) y en su detalle se ven las decisiones de los bloques (F-04 CA-6). Si la persona sale sin confirmar, el evento en `configuring` se borra. Antes de mostrar el resumen se completan el día, la hora, el responsable y el plazo de cada actividad y tarea (ver *Decisión*).

## Decisión · datos de actividades y tareas

Los bloques guardan solo el texto de cada elemento. Por eso `RecommendationScreen._eventWithDecisions` deja hoy `dayRelative 0`, `time '--:--'`, `'Sin responsable'` y 0 días. `'--:--'` no es una hora válida para `activities.activity_time` (`time not null`). Propuesta:

- **Opción A (recomendada, no cambia el formato de los bloques).** Los datos reales ya existen: el evento similar o típico del que salió cada bloque tiene sus filas en `activities` y `tasks`. Antes del resumen, `EventsService.completeDetails` busca el evento de origen de cada bloque (`block_origins` de la recomendación; si hay varios, el de fecha más reciente, que es del que salió el contenido) y, por nombre, copia `relative_day` y `activity_time` a cada actividad, y `days_before_due` y `responsible_id` a cada tarea. El responsable solo se copia si es miembro de la organización del usuario (el típico no tiene). Lo que no tenga par (algo que se agregó o se renombró al editar el bloque) se pide en el resumen: día y hora por actividad, y días antes por tarea. "Confirmar evento" no se habilita hasta completarlos. El responsable queda opcional ("Sin responsable"), porque `tasks.responsible_id` acepta nulo.
- **Opción B.** Guardar objetos en los bloques (`{"name": …, "day": 0, "time": "09:00"}`). Cambia `RecommendationsService`, `EditBlockScreen`, `EventCodes.items`, el seed y cómo F-07 muestra los bloques: es trabajo de F-04 y hay que acordarlo con Juan.
- **Opción C.** Migración que deja `activity_time` nulo y guardar con día 0 y sin hora. Es lo más corto, pero el evento pierde datos que sí estaban en el historial.

Se aprobó la opción A (2026-12-02).

## Preparación en Supabase

- Ninguna. Se usan `form_fields`, `activities`, `tasks` y `events` de la migración inicial.

## Piezas

- `lib/services/events_service.dart` · **cambia** · servicio.
  - `discardEvent(AuthUser user, String eventId) → Future<void>`: borra el evento solo si es de la organización del usuario y sigue en `configuring` (`eq('organization_id', …)`, `eq('status', 'configuring')`, AD-09). La recomendación, los bloques y las fechas se borran en cascada. Rechaza con `noAccess` a quien no es administrador. (T-26)
  - `completeDetails(AuthUser user, Event event) → Future<ConfirmationDetails>`: devuelve el evento con el día, la hora, el responsable y el plazo que encontró en el evento de origen de cada bloque (opción A), y las posiciones de las actividades y tareas sin pareja (`missingActivities`, `missingTasks`). `ConfirmationDetails` vive en `events_service.dart`; `ConfirmationDetails.allMissing(event)` pide todo cuando no hay de dónde sacar los datos. (T-27)
  - `confirmEvent(AuthUser user, Event event) → Future<Event>`: valida administrador y organización, borra las filas que el evento tenga en `form_fields`, `activities` y `tasks` (así un reintento tras una falla a medias no duplica), inserta las nuevas, pasa `status` a `configured` con `eq('status', 'configuring')` y devuelve el evento con `fetchEvent`. El estado se cambia de último: si algo falla antes, el evento sigue en `configuring` y no sale en la lista. Lanza `notFound` si el `update` no tocó ninguna fila. (T-28)
- `lib/models/event.dart` · **cambia** · `EventTask.responsibleId` (nulo si no tiene) y `ScheduleActivity.hasTime` (falso con `'--:--'`). `EventsService.eventColumns` pide `tasks(…, responsible_id, …)`. (T-27)
- `lib/screens/confirm_event_screen.dart` · **cambia** · Screen. Recibe `EventsService? service` (si no llega, usa el real). Dueña de `_event` (el evento completado), `_loadingDetails`, `_isSaving` y `_saveError`. (T-26, T-27, T-28)
  - T-26: "Salir sin guardar" llama a `discardEvent` y vuelve a la lista. La flecha del `AppBar` y el botón atrás del sistema regresan al paso 3 (F-06 A1, CA-3). Solo el botón "Cancelar" del resumen pregunta "¿Salir sin guardar?".
  - T-27: al abrir llama a `completeDetails`. Guarda lo que la persona escribe para lo que faltó.
  - T-28: "Confirmar evento" llama a `confirmEvent`.
- `lib/components/missing_details_inputs.dart` · **nueva** · componentes con campos de texto (guardan solo su borrador). `ActivityDetailsInput` pide el día y la hora (con `showTimePicker`) y avisa con `onChanged(int day, String? time)`. `TaskDetailsInput` pide los días antes y avisa con `onChanged(int? days)`, nulo mientras no sea un número de 0 en adelante. (T-27)
- `lib/pages/confirm_event_page.dart` · **cambia** · Page. Recibe `loadingDetails`, `askActivities` y `askTasks` (qué campos mostrar), `hasMissingDetails`, `saveError`, `onActivityChanged` y `onTaskChanged`. Muestra la sección "Datos por completar" y deshabilita "Confirmar evento" mientras falte algo o se esté guardando. Reintentar es volver a pulsar "Confirmar evento". (T-27, T-28)
- `lib/screens/temporality_screen.dart` · **cambia** · pasa `eventsService` a `ConfirmEventScreen`. (T-28)
- `test/helpers/fake_events_service.dart` · **cambia** · `discardEvent`, `completeDetails` y `confirmEvent` en memoria, con `failConfirm` y `leaveDetailsMissing`. (T-29)
- `test/features/events/recommendation_test.dart` · **cambia** · pasa el servicio de eventos falso, porque llega hasta la confirmación. (T-29)
- `test/features/events/temporality_and_confirmation_test.dart` · **cambia** · pruebas de F-06. (T-29)

## Estado

- `_ConfirmEventScreenState`: `_event` empieza con `widget.draft`. `_loadDetails()` espera `completeDetails` y, con `if (!mounted) return;`, reemplaza `_event`. Si falla, usa `ConfirmationDetails.allMissing` y lo que falte se pide igual.
- `_askActivities` y `_askTasks` dicen qué campos se muestran y no cambian mientras la persona escribe (así un campo no desaparece a mitad de un número). `_missingActivities` y `_missingTasks` dicen cuáles todavía no tienen datos válidos.
- Lo que escribe la persona para una actividad o tarea reemplaza ese elemento en `_event` con `copyWith`. No se guarda nada hasta confirmar.
- `_confirmEvent()` pone `_isSaving`, espera `confirmEvent` y, con `if (!mounted) return;`, muestra "Evento configurado" y entrega a `onEventCreated` el evento que devolvió el servicio. Si falla, apaga `_isSaving`, pone `_saveError` y el resumen sigue igual (CA-6).
- `_exitWithoutSaving()`: después de confirmar el diálogo, espera `discardEvent`. Si el borrado falla, igual sale: el evento queda en `configuring`, que no aparece en la lista ni sirve de evento similar.
- `EventsScreen._onEventCreated` no cambia: agrega el evento a la lista y abre su detalle, que lo vuelve a leer de Supabase.

## Datos

- `form_fields`: `event_id`, `name`, `is_required`, `sort_order` (posición en el bloque, desde 0).
- `activities`: `event_id`, `name`, `relative_day`, `activity_time` (`HH:mm`, nunca `'--:--'`).
- `tasks`: `event_id`, `name`, `responsible_id` (miembro de la organización o nulo), `days_before_due` (≥ 0).
- `events.status`: `configuring` → `configured`.
- Un bloque rechazado deja su tabla sin filas para ese evento (regla de F-06).
- Las fechas de F-05 ya quedaron en `suggested_dates` en el paso 3: confirmar no las vuelve a escribir.

## Paquetes y plataformas

- Ninguno.

## Errores

- Completando datos: "Preparando el resumen…".
- Guardando: "Guardando evento…" en el botón, que no se puede pulsar otra vez.
- Error: "No se pudo guardar el evento"; para reintentar se vuelve a pulsar "Confirmar evento" y lo decidido no se pierde.
- Datos que faltan: bajo cada actividad o tarea sin datos, "Escribe la hora de esta actividad" o "Escribe cuántos días antes vence".

## Tareas

- **T-26** `EventsService.discardEvent`; "Salir sin guardar" borra el evento en configuración; atrás vuelve al paso 3. · CA-3, CA-4 · depende de: T-24
  - Prueba: llega al resumen, pulsa "Cancelar" y "Salir sin guardar": el evento ya no está en `events`. Llega otra vez al resumen, pulsa la flecha atrás: vuelves al paso 3; vuelve al paso 2, cambia una decisión y avanza: el resumen muestra la decisión nueva.
- **T-27** `EventsService.completeDetails`, `EventTask.responsibleId` y los campos para lo que falte en el resumen (opción A). · CA-1 · depende de: T-26 y de que se apruebe la opción A
  - Prueba: crea un congreso presencial y acepta todo: el resumen muestra las horas reales del congreso 2025, sin campos por llenar. Edita el cronograma y agrega una actividad: el resumen pide su día y su hora y no deja confirmar hasta llenarlos.
- **T-28** `EventsService.confirmEvent`; "Confirmar evento" guarda filas y estado, con "Guardando evento…", error y reintento. · CA-1, CA-2, CA-6 · depende de: T-27
  - Prueba: confirma y ves "Evento configurado" y el detalle. En Supabase el evento queda `configured` con sus filas en las tres tablas. Vuelve a la lista: el evento aparece (CA-2) y su detalle muestra la decisión de cada bloque (F-04 CA-6). Sin internet ves "No se pudo guardar el evento" y el resumen sigue igual.
- **T-29** Pruebas de F-06 con el servicio de eventos falso. · CA-1 a CA-4 y CA-6 (CA-5, los 15 minutos, se mide a mano) · depende de: T-28
  - Prueba: `flutter test` pasa.

## Preguntas abiertas

- Si se cierra la app a mitad del asistente, el evento se queda en `configuring` para siempre. No sale en la lista ni sirve de similar, pero ocupa una fila. ¿Se limpian después (por ejemplo, al crear uno nuevo) o se deja así para el MVP?
- ¿Un evento configurado se puede volver a editar? (viene de F-06). Hoy F-07 edita las características; los bloques no.
- Del estándar de código quedan pendientes, porque tocan F-03 y F-04 o todo el asistente (se habla con Juan antes de cambiarlos): `onEventCreated` es `ValueChanged<Event>` en todas las pantallas del asistente, el asistente abre sus pasos con `MaterialPageRoute` y no con rutas nombradas, y ningún modelo del proyecto tiene `toMap`.

## Historial

- 0.2.0 · 2026-12-02 · Tras la crítica: si el evento ya quedó `configured` (la red falló justo después), un reintento lo devuelve en vez de fallar, y si falla la lectura final se devuelve el evento como configurado; los orígenes se desempatan por `created_at`; el resumen no muestra los recordatorios rechazados (F-05 CA-4) y los numera bien; la prueba de CA-3 vuelve hasta el paso 2 y cambia una decisión; imports `package:` y `void Function()` en `confirm_event_page.dart`. "Salir sin guardar" también está en el paso 3 (TS-05).
- 0.1.0 · 2026-12-02 · Primera versión.
