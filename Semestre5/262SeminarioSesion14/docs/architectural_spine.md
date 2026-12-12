---
documento: architectural_spine
proyecto: Tracks
version: 1.1.0
fecha: 2026-11-17
estado: aprobado
basado_en: [prd 1.1.0, requisitos 1.1.0]
---

# Architectural spine · Tracks

## Resumen

App Flutter para Android, iOS, web y macOS. El backend es Supabase: Auth para las cuentas, la base de datos para perfiles y canciones, y Storage para las fotos de perfil.

## Diagrama

```mermaid
flowchart LR
  user([Oyente]) --> app[App Flutter]
  app --> services[lib/services]
  app --> device[Galería y cámara del dispositivo]
  services --> sdk[supabase_flutter]
  sdk --> auth[Auth]
  sdk --> db[(Base de datos · profiles y tracks)]
  sdk --> storage[[Storage · bucket avatars]]
```

## Stack

- Frontend: Flutter 3.x y Dart 3.x. Plataformas: Android, iOS, web y macOS.
- SDK: `supabase_flutter`.
- Fotos: `image_picker` para la galería; `camera` (Android, iOS y web) y `camera_macos` (macOS) para la cámara.
- Backend: Supabase con Auth, base de datos (Postgres + PostgREST) y Storage.

## Qué cubre cada servicio

- **Auth**: cuentas con correo y contraseña, y la sesión guardada en el dispositivo.
- **Base de datos**: `profiles` (nombre, correo y URL de la foto) y `tracks` (las canciones de cada usuario).
- **Storage**: las fotos de perfil, en el bucket público `avatars`.

## Invariantes

### AD-01 · Solo los servicios hablan con Supabase

- **Regla:** las pantallas llaman a clases de `lib/services/`; solo ellas usan el cliente de Supabase.
- **Evita:** consultas repetidas por toda la app y pantallas imposibles de cambiar.

### AD-02 · El id del perfil es el id de Auth

- **Regla:** `profiles.id` es el id del usuario en Auth; cada canción guarda el `user_id` de su dueño.
- **Evita:** perfiles huérfanos y canciones que se mezclan entre usuarios.

### AD-03 · Cada foto con un nombre nuevo

- **Regla:** cada foto se sube a `avatars/<id del usuario>/<milisegundos>.jpg` y nunca se sobrescribe; el perfil guarda la URL pública de la foto elegida.
- **Evita:** que una caché muestre la foto vieja, y perder las fotos anteriores.

### AD-04 · Solo bytes

- **Regla:** la foto viaja como bytes (`Uint8List`) desde la galería o la cámara hasta Storage, sin `File` de `dart:io`.
- **Evita:** que la app deje de compilar para web.

## Diferido

- Borrar fotos del historial: cuando el PRD lo pida.
- RLS: la app es de práctica y no lo usa.

## Historial

- 1.1.0 · 2026-11-17 · Storage, paquetes de fotos, AD-03 y AD-04.
- 1.0.0 · 2026-11-04 · Aprobada.
- 0.1.0 · 2026-11-03 · Primera versión.
