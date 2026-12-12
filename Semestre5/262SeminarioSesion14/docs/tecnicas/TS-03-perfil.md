---
id: TS-03
titulo: Perfil
version: 1.0.0
fecha: 2026-11-17
estado: implementada
funcional: F-03 1.0.0
---

# TS-03 · Perfil

## Resumen

`ProfileScreen` lee la fila de `profiles` del usuario y la muestra. `ProfileAvatar` pinta la foto, o la inicial si no hay.

## Preparación en Supabase

- Ninguna.

## Piezas

- `lib/models/profile.dart` · **cambia** · campo `avatarUrl` (`String?`, columna `avatar_url`) en `fromMap` y `copyWith`. `toMap` no lo manda.
- `lib/services/profile_service.dart` · **cambia** · `getMyProfile() → Future<Profile>`.
- `lib/components/profile_avatar.dart` · **nueva** · componente. Recibe `name`, `avatarUrl` y `radius`; `CircleAvatar` con la foto o con la inicial.
- `lib/screens/profile_screen.dart` · **nueva** · Screen, ruta `/profile`. Avatar, nombre y correo.
- `lib/screens/home_screen.dart` · **cambia** · `IconButton` con `Icons.person` en el `AppBar` que abre `/profile`.

## Estado

- `_profile` (`Profile?`) en el State de `ProfileScreen`. `null` mientras carga.

## Datos

- Tabla `profiles`: lee `name`, `email` y `avatar_url`.

## Paquetes y plataformas

- Ninguno nuevo.

## Tareas

- **T-06** `avatarUrl` en `Profile` y `getMyProfile` · CA-1 · depende de: T-02
- **T-07** Componente `ProfileAvatar` con la inicial · CA-1 · depende de: ninguna
- **T-08** `ProfileScreen`, su ruta y el botón en `HomeScreen` · CA-1, CA-2 · depende de: T-06, T-07

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-17 · Implementada.
- 0.1.0 · 2026-11-16 · Primera versión.
