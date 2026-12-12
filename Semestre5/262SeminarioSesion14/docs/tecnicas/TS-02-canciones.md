---
id: TS-02
titulo: Canciones
version: 1.0.0
fecha: 2026-11-11
estado: implementada
funcional: F-02 1.0.0
---

# TS-02 · Canciones

## Resumen

Tabla `tracks` en Supabase. `TrackService` hace el CRUD y `HomeScreen` guarda la lista en su State.

## Preparación en Supabase

- Migración `create_tracks` con su `grant`, y `alter table tracks add column user_id uuid`.

## Piezas

- `lib/services/track_services.dart` · **nueva** · `getTracks() → Future<List<Track>>`, `createTrack(Track) → Future<Track>`, `deleteTrack(String id) → Future<void>`.
- `lib/screens/home_screen.dart` · **cambia** · carga en `initState`, agrega y borra con `setState`.

## Estado

- `_tracks` (`List<Track>`) en el State de `HomeScreen`. Se reemplaza la lista, no se muta.

## Datos

- Tabla `tracks`: `id`, `name`, `artist_name`, `image_url`, `user_id`.

## Paquetes y plataformas

- Ninguno nuevo.

## Tareas

- **T-04** `TrackService` y `HomeScreen` que lo usa · CA-1, CA-2 · depende de: ninguna
- **T-05** Canciones de cada usuario con `user_id` · CA-3 · depende de: T-01, T-04

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-11 · Implementada.
- 0.1.0 · 2026-11-05 · Primera versión.
