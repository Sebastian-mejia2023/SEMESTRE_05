---
id: TS-07
titulo: Consultar, editar y eliminar un evento
version: 0.1.0
fecha: 2026-12-01
estado: borrador
funcional: F-07 0.3.0
---

# TS-07 · Consultar, editar y eliminar un evento

## Resumen

`EventDetailScreen` vuelve a leer el evento con `EventsService.fetchEvent` al abrirlo, para mostrar lo que hay en Supabase y negar el acceso a otra organización. Editar y eliminar, que ya existían en la interfaz, pasan a guardarse con `updateEvent` y `deleteEvent`.

## Preparación en Supabase

- Ninguna. Las llaves foráneas de la migración inicial borran en cascada los campos, actividades, tareas, inscripciones y recomendaciones del evento.

## Piezas

- `lib/services/events_service.dart` · **cambia** · (T-12)
  - `fetchEvent(String eventId, AuthUser user) → Future<Event>`: `notFound` si no existe, `noAccess` si es de otra organización (CA-3).
  - `updateEvent(Event event) → Future<Event>`: guarda nombre, categoría, modalidad, tamaño estimado y fecha.
  - `deleteEvent(String eventId) → Future<void>`.
- `lib/screens/event_detail_screen.dart` · **cambia** · Screen. Recarga el evento al abrir, con carga, error y reintentar; edita y elimina con el servicio y avisa a `EventsScreen` solo si Supabase respondió bien. (T-13)
- `AGENTS.md` · **cambia** · *Estructura actual*: servicios en `lib/services/`, sin datos simulados en la lista. (T-14)
- `test/features/events/crud_events_flow_test.dart` · **cambia** · usa un `EventsService` falso en vez de `mockEvents`. (T-14)

## Estado

- `_EventDetailScreenState`: `_currentEvent` (arranca con el que llega de la lista y se reemplaza con el de Supabase), `_isLoading`, `_errorMessage`, `_noAccess` y `_isSaving`.

## Datos

- Mismas columnas que TS-02 (`EventsService.eventColumns`).
- `recommendation_blocks.suggested_content` y `final_content` guardan la lista de elementos del bloque como un arreglo JSON de textos (`["Nombre completo", "Correo"]`). `EventCodes.items` también acepta texto con un elemento por línea. Quien guarde bloques (F-04, F-06) usa `EventCodes.itemsValue`.

## Paquetes y plataformas

- Ninguno.

## Errores

- Cargando: "Cargando el evento…".
- Error: "No se pudo cargar el evento" y "Reintentar" (CA-5).
- Otra organización: "No tienes acceso a este evento" (CA-3, ya existe `_AccessDenied`).
- Al editar o eliminar sin conexión: `SnackBar` con "No se pudo guardar. Intenta de nuevo" y el evento queda como estaba.

## Tareas

- **T-12** `fetchEvent`, `updateEvent` y `deleteEvent` en `EventsService`. · CA-3, CA-5 · depende de: T-10
  - Prueba: `flutter analyze` sin errores; T-13 lo prueba en la app.
- **T-13** `EventDetailScreen` recarga el evento, y edita y elimina contra Supabase. · CA-1, CA-2, CA-3, CA-4, CA-5 · depende de: T-11, T-12
  - Prueba: abre un evento y ves sus bloques con su decisión; edita el nombre, vuelve a la lista, recarga la app y el nombre sigue cambiado; elimínalo y ya no aparece al recargar.
- **T-14** `AGENTS.md` y tests de eventos con un servicio falso. · depende de: T-13
  - Prueba: `flutter test` pasa sin conexión.

## Preguntas abiertas

- El estado de envío de cada recordatorio (F-07 CA-6) depende de `reminder_sends`, que escribe F-08; se agrega a la consulta cuando F-08 esté.

## Historial

- 0.1.0 · 2026-12-01 · Primera versión.
