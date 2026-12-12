---
id: TS-02
titulo: Consultar eventos anteriores
version: 0.1.0
fecha: 2026-12-01
estado: borrador
funcional: F-02 0.2.0
---

# TS-02 · Consultar eventos anteriores

## Resumen

`EventsService.fetchEvents` lee de Supabase los eventos configurados de la organización con todo su detalle en una sola consulta, y `Event.fromMap` los convierte al modelo de la app. `EventsScreen` deja los datos simulados y carga la lista desde el servicio, con sus estados de carga, vacío y error.

## Preparación en Supabase

- Ninguna: se usan las tablas de la migración inicial. Para ver eventos hace falta el conjunto de datos de referencia (RNF-05) cargado por la persona 1.

## Piezas

- `lib/models/event.dart` · **cambia** · modelo. `Event.fromMap` y `fromMap` en `RegistrationField`, `ScheduleActivity`, `EventTask`, `RecommendationBlock`, `SuggestedDate` y `EventRecommendation`. `EventCodes` traduce los valores de la base (`in_person`, `configured`, `accepted`, `form`…) a los enums. (T-10)
- `lib/services/events_service.dart` · **nueva** · servicio. (T-10)
  - `fetchEvents(AuthUser user) → Future<List<Event>>`: eventos de `user.organizationId`, `status = 'configured'`, `is_typical = false`, del más reciente al más antiguo.
  - Los errores salen como `EventsServiceException` con un `EventsError`: `noAccess`, `notFound`, `network`, `unknown`.
- `lib/screens/events_screen.dart` · **cambia** · Screen. Carga la lista con `fetchEvents` al abrir; sale `mockEvents`. Recibe un `EventsService?` opcional para los tests. (T-11)
- `lib/pages/events_page.dart` · **cambia** · Page. Recibe `isLoading`, `errorMessage` y `onRetry` y muestra cada estado. (T-11)

## Estado

- `_EventsScreenState`: `_events` (la lista que llega del servicio), `_isLoading`, `_errorMessage` y `_selectedCategory`. `_loadEvents()` los cambia con `setState`. Crear, editar y eliminar siguen actualizando `_events` en memoria después de guardar en Supabase.

## Datos

- Una consulta a `events` con sus relaciones (`EventsService.eventColumns`): `categories(name)`, el evento base por `base_event_id`, `registrations(count)`, `form_fields`, `activities`, `tasks` con `members(name)` y `recommendations` con sus bloques, orígenes y fechas sugeridas.
- `modality`: `in_person` · `virtual` · `hybrid`. `status`: `configuring` · `configured`.

## Paquetes y plataformas

- Ninguno.

## Errores

- Cargando: "Cargando eventos…".
- Vacío: "Tu organización todavía no tiene eventos" (ya existe en `EventsPage`).
- Error: "No se pudieron cargar los eventos" y el botón "Reintentar".

## Tareas

- **T-10** `Event.fromMap`, `EventCodes` y `EventsService.fetchEvents`. · CA-1, CA-2, CA-5 · depende de: T-01
  - Prueba: `flutter analyze` sin errores; T-11 lo prueba en la app.
- **T-11** `EventsScreen` y `EventsPage` cargan desde el servicio, con carga, vacío, error y reintentar; sale `mockEvents`. · CA-1, CA-4, CA-7, CA-8 · depende de: T-10
  - Prueba: con los datos de referencia ves los eventos de tu organización del más reciente al más antiguo; con una organización nueva ves el estado vacío; sin internet ves el error y "Reintentar" vuelve a cargar.

## Preguntas abiertas

- La lista trae todo el detalle de cada evento en una consulta. Con el tamaño del MVP basta; si crece, se puede traer el detalle al abrir el evento.

## Historial

- 0.1.0 · 2026-12-01 · Primera versión.
