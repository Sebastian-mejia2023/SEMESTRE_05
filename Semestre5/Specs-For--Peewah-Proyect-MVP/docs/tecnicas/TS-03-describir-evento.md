---
id: TS-03
titulo: Describir el evento
version: 0.2.0
fecha: 2026-12-02
estado: implementada
funcional: F-03 0.2.1
---

# TS-03 · Describir el evento

## Resumen

El paso 1 del asistente deja de armar el evento con datos simulados. Al pulsar "Siguiente", `NewEventScreen` llama a `EventsService.createEvent`, que inserta el evento en Supabase con estado `configuring` y devuelve el `Event` con su id real. Ese evento es el que recibe el paso 2 (F-04). Mientras guarda se muestra "Guardando…", y si falla se queda en el formulario con los datos escritos.

## Preparación en Supabase

- Tabla `categories` con una fila por tipo de evento, con el mismo texto que `EventCategory.label`: `Congreso`, `Feria`, `Seminario`, `Taller`. Las carga el `supabase/seed.sql`.
- Ninguna migración nueva: se usa la tabla `events` de la migración inicial.

## Piezas

- `lib/services/events_service.dart` · **cambia** · servicio. (T-15)
  - `createEvent(AuthUser user, EventDraft draft) → Future<Event>`: busca el `category_id` por nombre, inserta en `events` con `organization_id = user.organizationId`, `created_by = user.id`, `status = 'configuring'`, `is_typical = false` y `base_event_id` si el evento nace de uno anterior, y devuelve el evento con las mismas columnas que `fetchEvent`.
  - Los errores salen como `EventsServiceException`, igual que en TS-02.
- `lib/models/event.dart` · **cambia** · modelo. `EventDraft` (nombre, categoría, modalidad, asistentes estimados, fecha y evento base) como clase inmutable. (T-15)
- `lib/screens/new_event_screen.dart` · **cambia** · Screen. Es la dueña del formulario y de si está guardando. Recibe un `EventsService?` opcional para los tests. Deja de usar `buildMockEventFromForm` (sigue en `mock_events.dart` para el resto del asistente y sus pruebas). (T-16)
- `lib/pages/new_event_page.dart` · **cambia** · Page. Recibe `isSaving` y `saveError` y los dibuja; no habla con Supabase. (T-16)
- `lib/screens/events_screen.dart` y `lib/screens/event_detail_screen.dart` · **cambian** · Screens. Pasan `EventsService` y `RecommendationsService` a `NewEventScreen` (también desde "Usar como base" y "Editar"). (T-16)

## Estado

- `_NewEventScreenState`: los campos del formulario que ya tiene, más `_isSaving`, `_saveError` y `_createdEvent` (el evento que ya se guardó, o nulo). `_save()` valida, pone `_isSaving` en verdadero con `setState`, espera `createEvent` y, con `if (!mounted) return;`, navega al paso 2 o muestra el error.
- Si la persona vuelve del paso 2 y cambia un dato, `_createdEvent` ya existe: `_save()` llama a `updateEvent` con su id en vez de `createEvent`, así queda una sola fila en `events` y no un duplicado. `updateEvent` también guarda `base_event_id`, y `Event.copyWith(clearBase: true)` permite quitar el evento base.
- Si en esa segunda vez cambió el tipo o la modalidad, `_save()` pone `_regeneratePending` y abre el paso 2 con `regenerate: true` para que arme las sugerencias de nuevo (TS-04). La bandera solo se quita cuando el paso 2 avisa con `onGenerated` que las armó; si falló y la persona volvió, la siguiente vez sigue regenerando.
- `EventsService.createEvent` rechaza con `noAccess` a quien no es administrador, y `updateEvent(AuthUser user, Event event)` solo actualiza eventos de la organización del usuario (`eq('organization_id', …)`, AD-09) y lanza `notFound` si no tocó ninguna fila.
- El mensaje de error de `_save()` depende del `EventsError`: `noAccess`, `notFound`, `network` o `unknown`.
- El campo de asistentes va dentro de un `KeyedSubtree` con la llave del evento base, para que muestre el tamaño del nuevo evento de referencia.
- El evento creado viaja al paso 2 por el constructor de `RecommendationScreen`. No se guarda en una variable global.

## Datos

- `events`: `organization_id`, `category_id`, `base_event_id`, `name`, `modality` (`in_person`, `virtual`, `hybrid`), `estimated_size` (mayor que cero), `event_date`, `status = 'configuring'`, `is_typical = false`, `created_by`.
- El formulario sigue validando en el cliente los cinco campos obligatorios. El selector de fecha solo permite desde hoy en adelante (CA-3).

## Paquetes y plataformas

- Ninguno.

## Errores

- Guardando: "Guardando…".
- Sin conexión o error de Supabase: "No se pudo guardar. Revisa tu conexión", con los datos del formulario intactos y el botón para reintentar.
- Campos vacíos: cada campo muestra su mensaje ("Escribe el nombre del evento", "Selecciona el tipo de evento", "Selecciona la modalidad"…).

## Tareas

- **T-15** `EventDraft` y `EventsService.createEvent`. · CA-1, CA-5 · depende de: T-10
  - Prueba: `flutter analyze` sin errores; T-16 lo prueba en la app.
- **T-16** `NewEventScreen` y `NewEventPage` guardan el evento al pulsar "Siguiente", con "Guardando…", error que conserva los datos y reintento, y actualizan la misma fila si se vuelve del paso 2. · CA-1 a CA-9 · depende de: T-15
  - Prueba: llena los cinco campos y pulsa "Siguiente": aparece el evento en la tabla `events` con estado `configuring`. Vuelve del paso 2, cambia la fecha y pulsa "Siguiente": la tabla sigue con una sola fila y trae la fecha nueva. Sin internet ves el error y los datos siguen escritos. Con un campo vacío o una fecha pasada ves el mensaje y no se guarda nada. Volver desde el paso 2 conserva el formulario.
- **T-17** Pruebas de F-03 con un servicio falso. · CA-1, CA-2, CA-4 a CA-9 (CA-3, el selector de fecha, se comprueba a mano) · depende de: T-16
  - Prueba: `flutter test` pasa.

## Preguntas abiertas

- Un evento que se queda en `configuring` porque se abandonó el asistente lo descarta F-06 (CA de salida sin confirmar). No se trata aquí.

## Historial

- 0.2.0 · 2026-12-02 · Tras la crítica: regenerar no se pierde si falla el paso 2, validación de administrador y organización en el servicio, mensajes por tipo de error y asistentes que siguen al evento base.
- 0.1.0 · 2026-12-02 · Primera versión.
