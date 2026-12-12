# AGENTS.md

App Flutter de práctica de la sesión 14 del Seminario: una lista de tracks
guardada en la tabla `tracks` de Supabase, con registro e inicio de sesión
por Supabase Auth, un perfil y la foto de perfil en Supabase Storage.

## Cómo se trabaja

El proyecto sigue Spec Driven Development. Todo está en `docs/`:

- `prd.md`, `requisitos.md` y `architectural_spine.md`.
- `specs/`: las specs funcionales (`F-xx`), sin tecnología.
- `tecnicas/`: las specs técnicas (`TS-xx`), una por spec funcional, con
  sus tareas `T-xx`.
- `impl_progress.md`: el manifiesto de la implementación. Dice qué tareas
  están hechas (`[x]`) y cuáles faltan (`[ ]`).
- `standard_code.md`: las reglas del código. Léelo antes de escribir código.

Las skills están en `.agents/skills/` y en `.claude/skills/` (son las mismas).
Para implementar, usa la skill `sdd-implementar`; para pasar una spec
funcional a técnica, `sdd-tecnicas`.

## Estructura

- `lib/main.dart`: `MaterialApp` con la tabla de rutas nombradas.
- `lib/models/`: `Track` y `Profile`, con `fromMap`, `toMap` y `copyWith`.
- `lib/components/`: widgets reutilizables.
- `lib/screens/`: pantallas con `Scaffold`. La ruta inicial es `/login`, o
  `/home` si hay sesión.
- `lib/services/`: las únicas clases que hablan con Supabase o con el
  dispositivo (galería y cámara).

## La tabla tracks

- `id` uuid, llave primaria, la genera la base de datos.
- `name` text, obligatorio.
- `artist_name` text, obligatorio.
- `image_url` text, puede ser null. Si llega null, la app usa
  `Track.defaultImageUrl` (`https://picsum.photos/400`).
- `user_id` uuid, el dueño.

## La tabla profiles

- `id` uuid, llave primaria. Es el `id` del usuario en Auth.
- `name` text, obligatorio.
- `email` text, obligatorio.
- `avatar_url` text, puede ser null: la URL pública de la foto de perfil.

## Storage

- Bucket **público** `avatars`.
- Cada foto va en `<id del usuario>/<milisegundos>.jpg`. Nunca se
  sobrescribe ni se borra: las fotos viejas son el historial.

## Reglas

- Las de `docs/standard_code.md`.
- Sin RLS en las tablas: la app es de práctica.
- No inventes tablas, columnas ni buckets: si hace falta uno, pregunta.
