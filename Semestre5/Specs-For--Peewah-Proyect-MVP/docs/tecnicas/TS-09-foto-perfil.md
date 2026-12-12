---
id: TS-09
titulo: Foto de perfil
version: 0.1.0
fecha: 2026-12-01
estado: borrador
funcional: F-09 0.1.0
---

# TS-09 · Foto de perfil

## Resumen

`ProfileService` escoge la imagen de la galería con `image_picker`, la sube al bucket público `avatars` y guarda su ruta en `members.avatar_path`. `ProfileScreen` en `/perfil` recarga el miembro con `AuthService.currentUser()` y muestra la foto con el componente `MemberAvatar`.

## Preparación en Supabase

- Aplicar la migración `supabase/migrations/20261202040000_avatars_storage.sql` con `supabase db push`. Crea la columna `members.avatar_path`, el bucket público `avatars` y dos policies sobre `storage.objects`: leer para todos y subir solo dentro de la carpeta propia (`<uuid de Auth>/…`). Lo hace quien tenga acceso al proyecto con el CLI.

## Piezas

- `supabase/migrations/20261202040000_avatars_storage.sql` · **nueva** · migración. (T-06)
- `lib/models/auth_user.dart` · **cambia** · agrega `userId` (el uuid de Auth) y `avatarPath`, con `fromMap`, `toMap` y `copyWith`. (T-06)
- `lib/services/auth_service.dart` · **cambia** · el `select` de `members` trae `user_id` y `avatar_path`. (T-06)
- `lib/services/profile_service.dart` · **nueva** · servicio. (T-07)
  - `pickImage() → Future<PickedImage?>`: la galería, a 512 px de ancho y calidad 80; `null` si se cancela.
  - `uploadAvatar(AuthUser user, PickedImage image) → Future<AuthUser>`: sube a `avatars/<userId>/<marca de tiempo>.<extensión>`, actualiza `members.avatar_path` y devuelve el usuario con `copyWith`.
  - `avatarUrl(AuthUser user) → String?`: la URL pública, o `null` sin foto.
- `lib/components/member_avatar.dart` · **nueva** · componente. Recibe `name`, `imageUrl` y `size`; muestra la foto redonda o las iniciales, también si la imagen no carga. (T-08)
- `lib/screens/profile_screen.dart` · **nueva** · Screen en `/perfil`. (T-08, T-09)
- `lib/screens/events_screen.dart` · **cambia** · botón "Mi perfil" en el `AppBar` que abre `/perfil` con el usuario. (T-08)
- `lib/main.dart` · **cambia** · ruta `/perfil`. (T-08)
- `test/helpers/test_users.dart` · **cambia** · los usuarios de prueba llevan `userId`. (T-06)

## Estado

- `_ProfileScreenState`: `_user` (arranca con el de `arguments` y se reemplaza con el que llega de Supabase), `_isLoading`, `_loadError` y `_isUploading`. Cambian con `setState`.

## Datos

- `members.avatar_path` (`text`, vacía si no hay foto).
- Bucket `avatars`, público. Ruta: `<uuid de Auth>/<marca de tiempo>.<extensión>`. Cada foto nueva tiene su propia ruta, así la URL cambia y la app no muestra la foto vieja desde la caché.

## Paquetes y plataformas

- `image_picker` · escoger la foto de la galería.
  - iOS: `NSPhotoLibraryUsageDescription` en `ios/Runner/Info.plist`.
  - macOS: `com.apple.security.files.user-selected.read-only` y `com.apple.security.network.client` en los dos `.entitlements` (sin el segundo, la app de macOS tampoco llega a Supabase).
  - Android y web: nada.

## Navegación

- Eventos → `pushNamed('/perfil', arguments: user)`. Volver con la flecha del `AppBar`.

## Errores

- Al abrir sin conexión: "No se pudo conectar. Revisa tu conexión" y el botón "Reintentar".
- Al subir: `SnackBar` con "No se pudo subir la foto. Intenta de nuevo"; la foto anterior se queda.
- Mientras sube, el botón dice "Subiendo foto…" y no se puede pulsar.

## Tareas

- **T-06** Migración de `avatar_path`, bucket y policies; `userId` y `avatarPath` en `AuthUser`. · CA-2 · depende de: T-01
  - Prueba: después de `supabase db push`, en el dashboard aparecen la columna en `members` y el bucket `avatars`.
- **T-07** `ProfileService`: galería, subida y URL pública. · CA-1, CA-4, CA-5 · depende de: T-06
  - Prueba: `flutter analyze` sin errores; T-09 lo prueba en la app.
- **T-08** `MemberAvatar`, `ProfileScreen` con los datos y la foto, ruta `/perfil` y botón "Mi perfil" en Eventos. · CA-3 · depende de: T-07
  - Prueba: con un miembro sin foto, abre "Mi perfil" y ves tus iniciales, tu nombre, tu correo, tu organización y tu rol.
- **T-09** "Cambiar foto": escoger, subir, mostrar y los errores. · CA-1, CA-2, CA-4, CA-5 · depende de: T-08
  - Prueba: escoge una imagen y la ves en tu perfil; en Storage aparece en `avatars/<tu uuid>/`; cierra y abre la app y sigue ahí; cancela la galería y nada cambia; sin internet ves el error y la foto anterior.

## Preguntas abiertas

- Las fotos viejas se quedan en el bucket. Se pueden borrar al subir una nueva si hace falta ahorrar espacio.

## Historial

- 0.1.0 · 2026-12-01 · Primera versión.
