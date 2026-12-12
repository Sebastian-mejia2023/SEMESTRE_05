---
id: TS-04
titulo: Foto de perfil
version: 1.0.0
fecha: 2026-11-17
estado: aprobada
funcional: F-04 1.0.0
---

# TS-04 · Foto de perfil

## Resumen

*Cambiar foto* abre un modal inferior (`showModalBottomSheet`) con las fuentes de la foto. La foto llega como bytes, sube al bucket público `avatars` con un nombre nuevo y su URL pública queda en `profiles.avatar_url`.

## Preparación en Supabase

Esto se hace a mano, antes de la primera tarea:

1. Migración `add_avatar_url`: `alter table public.profiles add column avatar_url text;`
2. En *Storage*, un bucket nuevo llamado `avatars`, con *Public bucket* encendido.
3. En *Storage → Policies*, sobre el bucket `avatars`, para el rol `authenticated`:
   - una policy de **INSERT**, para subir (T-09);
   - una policy de **SELECT**, para listar el historial (T-12).

## Piezas

- `lib/components/photo_source_sheet.dart` · **nueva** (T-09) · componente. El contenido del modal: el título «Cambiar foto de perfil» y un `ListTile` por fuente, cada uno con su función. T-09 lo crea solo con *Elegir de la galería* (`onGallery`); T-11 le agrega *Tomar una foto* (`onCamera`) y T-12 *Mis fotos anteriores* (`onHistory`).
- `lib/services/photo_service.dart` · **nueva** (T-09) · `pickFromGallery() → Future<Uint8List?>`. `image_picker` con `maxWidth: 512`, `maxHeight: 512` e `imageQuality: 80`; `null` si se cancela.
- `lib/services/storage_service.dart` · **nueva** (T-09) · `uploadAvatar(Uint8List bytes) → Future<String>`: sube con `uploadBinary` a `<id del usuario>/<milisegundos>.jpg` con `contentType: 'image/jpeg'` y devuelve `getPublicUrl`. **Cambia** (T-12) · `getMyAvatars() → Future<List<String>>`: `list(path: <id del usuario>)`, solo los `.jpg`, el más reciente primero, como URLs públicas.
- `lib/services/profile_service.dart` · **cambia** (T-09) · `updateAvatarUrl(String url) → Future<void>`.
- `lib/screens/profile_screen.dart` · **cambia** (T-09, T-11, T-12) · un `OutlinedButton.icon` *Cambiar foto* bajo el círculo abre el modal con `showModalBottomSheet`. La Screen le pasa al componente una función por opción, y cada función primero cierra el modal con `Navigator.pop` (con el `context` del `builder` del modal) y después sigue. Mientras sube: `CircularProgressIndicator` encima del círculo, con un `Stack`, y el botón deshabilitado. Si falla la subida: `SnackBar` con «No se pudo subir la foto». T-11 y T-12 agregan su función al modal.
- `lib/screens/home_screen.dart` · **cambia** (T-10) · el `IconButton` de perfil muestra `ProfileAvatar` (radio 16) en vez de `Icons.person`.
- `lib/screens/camera_screen.dart` · **nueva** (T-11) · Screen, ruta `/camera`. Vista de la cámara y botón *Tomar foto*; devuelve los bytes con `Navigator.pop(context, bytes)`. Si no hay cámara o falla, muestra «No se pudo abrir la cámara» en lugar de la vista.
- `lib/screens/avatar_history_screen.dart` · **nueva** (T-12) · Screen, ruta `/avatar-history`. Recibe la URL actual en `arguments` y devuelve la elegida con `pop`.
- `lib/components/avatar_grid.dart` · **nueva** (T-12) · componente. Cuadrícula de 3 columnas; recibe `urls`, `selectedUrl` (con borde) y `onSelect(String)`.
- `lib/main.dart` · **cambia** (T-11, T-12) · las rutas `/camera` y `/avatar-history`.

## Estado

- `ProfileScreen`: `_profile` se reemplaza con `copyWith(avatarUrl: url)` después de `updateAvatarUrl`; `_uploading` (bool) mientras sube.
- `HomeScreen`: `_profile` (`Profile?`), cargado en `initState` y otra vez al volver de `/profile`.
- `CameraScreen`: el controlador de la cámara y `_error` (String).
- `AvatarHistoryScreen`: `_urls` (`List<String>?`), `null` mientras carga.

## Datos

- `profiles.avatar_url` text, puede ser null.
- Bucket público `avatars`, archivos en `<id del usuario>/<milisegundos>.jpg`. Nunca se sobrescribe ni se borra (AD-03).

## Paquetes y plataformas

- `image_picker` (T-09). iOS: `NSPhotoLibraryUsageDescription` en `ios/Runner/Info.plist`. macOS: `com.apple.security.files.user-selected.read-only` en `DebugProfile.entitlements` y `Release.entitlements`. Android y web: nada.
- `camera` (T-11), para Android, iOS y web. Cámara frontal si hay, `ResolutionPreset.medium`, `enableAudio: false`. iOS: `NSCameraUsageDescription`. Android: nada, el paquete trae el permiso. Web: solo en `localhost` o `https`.
- `camera_macos` (T-11), para macOS. `CameraMacOSView` con `pictureFormat: PictureFormat.jpg`, `resolution: PictureResolution.medium` y `enableAudio: false`. `NSCameraUsageDescription` en `macos/Runner/Info.plist` y `com.apple.security.device.camera` en las dos entitlements.
- Se elige el paquete con `!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS`.
- Los tres paquetes traen código nativo: después de agregarlos hay que detener la app y volver a correrla.
- Con `imageQuality`, `image_picker` entrega JPEG en Android e iOS. En web y macOS puede llegar otro formato; se sube igual como `image/jpeg` y el navegador lo muestra.
- Textos de los permisos: «La app usa tus fotos para elegir tu foto de perfil.» y «La app usa la cámara para tomar tu foto de perfil.».

## Tareas

- **T-09** Cambiar la foto desde la galería: modal inferior con *Elegir de la galería*, subir a `avatars` y mostrarla en el perfil · CA-1, CA-2, CA-3, CA-4, CA-5 · depende de: T-08
  - Prueba: en el perfil, *Cambiar foto* → sube el modal → *Elegir de la galería* → la foto aparece en el círculo y en *Storage → avatars* hay un archivo nuevo. Al cerrar y abrir la app sigue ahí.
- **T-10** La foto de perfil en el botón de perfil de `HomeScreen`, con la inicial si no hay · CA-6 · depende de: T-09
  - Prueba: sin foto se ve la inicial; después de cambiarla en el perfil y volver con *atrás*, se ve la foto.
- **T-11** Tomar la foto con la cámara en Android, iOS, web y macOS: opción *Tomar una foto* en el modal y `CameraScreen` · CA-7, CA-8 · depende de: T-09
  - Prueba: *Tomar una foto* → se ve la cámara → *Tomar foto* → vuelve al perfil con la foto nueva. En el simulador de iOS dice «No se pudo abrir la cámara».
- **T-12** Historial de fotos: opción *Mis fotos anteriores* en el modal y `AvatarHistoryScreen` · CA-9, CA-10, CA-11 · depende de: T-09
  - Prueba: con tres fotos subidas se ven las tres, la actual con borde; al tocar otra vuelve al perfil con esa foto.

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-17 · Aprobada.
- 0.1.0 · 2026-11-17 · Primera versión, con la skill `sdd-tecnicas`.
