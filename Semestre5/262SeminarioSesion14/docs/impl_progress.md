# Avance de la implementación · Tracks

Actualizado: 2026-11-17 · Hechas: 8 de 12

Lo escribe la skill `sdd-tecnicas` (tareas nuevas, `[ ]`) y lo marca la skill `sdd-implementar` (`[x]`). Una tarea se marca cuando pasa `flutter analyze` sin errores. La prueba a mano la haces tú: si falla, desmárcala y vuelve a pedirla.

## TS-01 · Cuenta y sesión

- [x] **T-01** `AuthService` con registro, entrada, salida y sesión · CA-1, CA-3 · depende de: ninguna
  - Hecha: 2026-11-10
  - Archivos: `lib/services/auth_service.dart`
  - Notas: nada.
- [x] **T-02** `ProfileService.createProfile` y errores de Auth en las dos pantallas · CA-1, CA-2, CA-3 · depende de: T-01
  - Hecha: 2026-11-10
  - Archivos: `lib/services/profile_service.dart`, `lib/screens/login_screen.dart`, `lib/screens/signup_screen.dart`
  - Notas: con la confirmación de correo encendida, `signUp` no deja sesión y falla `createProfile`.
- [x] **T-03** Ruta inicial según la sesión y cerrar sesión con `pushNamedAndRemoveUntil` · CA-4, CA-5 · depende de: T-01
  - Hecha: 2026-11-11
  - Archivos: `lib/main.dart`, `lib/screens/home_screen.dart`
  - Notas: nada.

## TS-02 · Canciones

- [x] **T-04** `TrackService` y `HomeScreen` que lo usa · CA-1, CA-2 · depende de: ninguna
  - Hecha: 2026-11-06
  - Archivos: `lib/services/track_services.dart`, `lib/screens/home_screen.dart`
  - Notas: el `id` lo genera la base de datos.
- [x] **T-05** Canciones de cada usuario con `user_id` · CA-3 · depende de: T-01, T-04
  - Hecha: 2026-11-11
  - Archivos: `lib/services/track_services.dart`
  - Notas: nada.

## TS-03 · Perfil

- [x] **T-06** `avatarUrl` en `Profile` y `getMyProfile` · CA-1 · depende de: T-02
  - Hecha: 2026-11-17
  - Archivos: `lib/models/profile.dart`, `lib/services/profile_service.dart`
  - Notas: `toMap` no manda `avatar_url`, así el registro funciona aunque la columna todavía no exista.
- [x] **T-07** Componente `ProfileAvatar` con la inicial · CA-1 · depende de: ninguna
  - Hecha: 2026-11-17
  - Archivos: `lib/components/profile_avatar.dart` (nuevo)
  - Notas: nada.
- [x] **T-08** `ProfileScreen`, su ruta y el botón en `HomeScreen` · CA-1, CA-2 · depende de: T-06, T-07
  - Hecha: 2026-11-17
  - Archivos: `lib/screens/profile_screen.dart` (nuevo), `lib/main.dart`, `lib/screens/home_screen.dart`
  - Notas: nada.

## TS-04 · Foto de perfil

- [ ] **T-09** Cambiar la foto desde la galería: modal inferior con *Elegir de la galería*, subir a `avatars` y mostrarla en el perfil · CA-1, CA-2, CA-3, CA-4, CA-5 · depende de: T-08
- [ ] **T-10** La foto de perfil en el botón de perfil de `HomeScreen`, con la inicial si no hay · CA-6 · depende de: T-09
- [ ] **T-11** Tomar la foto con la cámara en Android, iOS, web y macOS: opción *Tomar una foto* en el modal y `CameraScreen` · CA-7, CA-8 · depende de: T-09
- [ ] **T-12** Historial de fotos: opción *Mis fotos anteriores* en el modal y `AvatarHistoryScreen` · CA-9, CA-10, CA-11 · depende de: T-09
