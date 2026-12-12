---
id: TS-01
titulo: Cuenta y sesión
version: 1.0.0
fecha: 2026-11-11
estado: implementada
funcional: F-01 1.0.0
---

# TS-01 · Cuenta y sesión

## Resumen

Supabase Auth con correo y contraseña. `AuthService` envuelve Auth y `ProfileService` crea la fila de `profiles` con el id que devuelve el registro.

## Preparación en Supabase

- Migración `create_profiles`: tabla `profiles` (`id` uuid llave primaria, `name` y `email` text) con su `grant`.
- Confirmación de correo apagada en *Authentication → Sign In / Providers*.

## Piezas

- `lib/services/auth_service.dart` · **nueva** · `signUp(email, password) → Future<String>` (el id), `signIn`, `signOut`, `isLoggedIn() → bool`.
- `lib/services/profile_service.dart` · **nueva** · `createProfile(Profile profile) → Future<void>`.
- `lib/models/profile.dart` · **nueva** · `Profile` con `fromMap`, `toMap` y `copyWith`.
- `lib/screens/login_screen.dart` y `signup_screen.dart` · **cambian** · llaman a los servicios y muestran el error.
- `lib/main.dart` · **cambia** · `initialRoute` según `isLoggedIn()`.

## Estado

- `_error` (String) en el State de `LoginScreen` y de `SignupScreen`, con el mensaje de la `AuthException`.

## Datos

- Tabla `profiles`: `id`, `name`, `email`.

## Paquetes y plataformas

- `supabase_flutter` · ya estaba.

## Tareas

- **T-01** `AuthService` con registro, entrada, salida y sesión · CA-1, CA-3 · depende de: ninguna
- **T-02** `ProfileService.createProfile` y errores de Auth en las dos pantallas · CA-1, CA-2, CA-3 · depende de: T-01
- **T-03** Ruta inicial según la sesión y cerrar sesión con `pushNamedAndRemoveUntil` · CA-4, CA-5 · depende de: T-01

## Preguntas abiertas

- Ninguna.

## Historial

- 1.0.0 · 2026-11-11 · Implementada.
- 0.1.0 · 2026-11-05 · Primera versión.
