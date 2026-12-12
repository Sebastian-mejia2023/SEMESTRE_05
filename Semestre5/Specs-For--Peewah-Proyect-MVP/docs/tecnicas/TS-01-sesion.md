---
id: TS-01
titulo: Registrarse, iniciar y cerrar sesión
version: 0.1.0
fecha: 2026-12-01
estado: borrador
funcional: F-01 0.2.0
---

# TS-01 · Registrarse, iniciar y cerrar sesión

## Resumen

`AuthService` es la única pieza que habla con Supabase Auth y con las tablas `organizations` y `members`, y devuelve un `AuthUser` con la organización y el rol. Una `StartScreen` en `/` decide a dónde ir según la sesión guardada; `LoginScreen` y `RegisterScreen` llaman al servicio y navegan con rutas nombradas.

## Preparación en Supabase

- Authentication → Sign In / Providers: *Email* habilitado y *Allow new users to sign up* activo. Ya están así.
- *Confirm email* desactivado, para que el registro entre directo (A4). Si se deja activo, la app sigue el flujo A7. Lo cambia quien tenga rol de administrador en el proyecto.
- Ninguna tabla nueva: se usan `organizations` y `members` de la migración inicial.

## Piezas

- `lib/models/auth_user.dart` · **cambia** · modelo. `supabase_flutter` también exporta una clase `AuthUser`: los archivos que importan los dos lo importan con `hide AuthUser`. Agrega `AuthUser.fromMap(Map<String, dynamic> member, String email)`, que lee una fila de `members` con su `organizations(name)`, y `copyWith`. El rol de la tabla (`administrator`, `collaborator`) se traduce a `UserRole`. (T-01)
- `lib/services/auth_service.dart` · **nueva** · servicio. (T-01)
  - `currentUser() → Future<AuthUser?>`: `null` si no hay sesión guardada; si la hay, carga su miembro.
  - `signIn(String email, String password) → Future<AuthUser>`.
  - `signUp({required String name, required String organizationName, required String email, required String password}) → Future<AuthUser?>`: crea la cuenta, la organización y el miembro `administrator`; devuelve `null` si Supabase pide confirmar el correo (A7).
  - `signOut() → Future<void>`.
  - Los errores salen como `AuthServiceException` con un `AuthError`: `invalidCredentials`, `emailNotConfirmed`, `emailInUse`, `invalidEmail`, `weakPassword`, `noOrganization`, `network`, `unknown`.
- `lib/utils/auth_messages.dart` · **nueva** · `authErrorMessage(Object error) → String`: el texto en español de cada `AuthError`. (T-01)
- `lib/screens/start_screen.dart` · **nueva** · Screen en `/`. Muestra un indicador, llama a `currentUser()` y reemplaza la ruta por `/eventos` (con el `AuthUser` en `arguments`) o por `/login`. Si falla la conexión, va a `/login`. (T-02)
- `lib/pages/login_page.dart` · **cambia** · Page. Sale el bloque de accesos rápidos de prueba y el texto de prototipo. Recibe `isLoading`, `errorMessage` y `onRegister`, y avisa con `Function()` y `Function(String)`. (T-03)
- `lib/screens/login_screen.dart` · **cambia** · Screen en `/login`. Guarda correo, contraseña, `_isLoading` y `_errorMessage`; llama a `signIn` y va a `/eventos`. Sale el import de `mock_users.dart`. (T-03)
- `lib/pages/register_page.dart` · **nueva** · Page con nombre, organización, correo y contraseña, `isLoading`, `errorMessage` y `onBack`. (T-04)
- `lib/screens/register_screen.dart` · **nueva** · Screen en `/registro`. Valida que no haya campos vacíos y que la contraseña tenga 6 caracteres o más, llama a `signUp` y va a `/eventos`, o vuelve a `/login` con el aviso de A7. (T-04)
- `lib/screens/events_screen.dart` · **cambia** · `_confirmLogout` llama a `AuthService.signOut()` y luego a `pushNamedAndRemoveUntil('/login', …)`. (T-05)
- `lib/main.dart` · **cambia** · rutas `/`, `/login`, `/registro` y `/eventos`; `/eventos` construye `EventsScreen` con el `AuthUser` de `arguments`. (T-02)

## Estado

- `StartScreen`: ninguno; solo decide la ruta.
- `_LoginScreenState`: `_email`, `_password`, `_obscurePassword`, `_isLoading`, `_errorMessage`. Cambian con `setState` al escribir, al enviar y al recibir la respuesta.
- `_RegisterScreenState`: `_name`, `_organizationName`, `_email`, `_password`, `_obscurePassword`, `_isLoading`, `_errorMessage`.
- La sesión la guarda `supabase_flutter` en el dispositivo; la app no la copia.

## Datos

- `auth.users`: la cuenta (correo y contraseña).
- `organizations`: `name`. El registro inserta una fila y lee su `id`.
- `members`: `organization_id`, `user_id` (el `id` de la cuenta, AD-03), `name`, `role`. El registro inserta `role = 'administrator'`. El inicio de sesión lee `members` con `select('id, name, role, organization_id, organizations(name)')` filtrando por `user_id`.

## Paquetes y plataformas

- Ninguno nuevo: `supabase_flutter` ya está.
- Sale `flutter_bloc` del `pubspec.yaml`: ningún archivo lo usaba.
- macOS: `com.apple.security.network.client` en los dos `.entitlements`, o la app no puede llamar a Supabase (se agrega con TS-09).

## Navegación

- `/` → `StartScreen` → `pushReplacementNamed('/eventos', arguments: user)` o `pushReplacementNamed('/login')`.
- `/login` → `pushReplacementNamed('/eventos', arguments: user)`; "Crear cuenta" → `pushNamed('/registro')`.
- `/registro` → `pushNamedAndRemoveUntil('/eventos', …, arguments: user)`; con A7, `pop` y el aviso en un `SnackBar`.
- Cerrar sesión → `pushNamedAndRemoveUntil('/login', (route) => false)`.

## Errores

- Texto rojo bajo el formulario, que se borra al volver a enviar:
  - `invalidCredentials` → "Correo o contraseña incorrectos" (CA-2).
  - `emailInUse` → "Ya existe una cuenta con ese correo" (CA-8).
  - `emailNotConfirmed` → "Confirma tu correo antes de iniciar sesión" (A7).
  - `invalidEmail` → "Escribe un correo válido".
  - `weakPassword` → "La contraseña debe tener al menos 6 caracteres".
  - `noOrganization` → "Tu cuenta no pertenece a ninguna organización" (A6).
  - `network` → "No se pudo conectar. Revisa tu conexión" (CA-5).
  - `unknown` → "Algo salió mal. Intenta de nuevo".
- Mientras carga, el botón muestra su indicador y no se puede volver a pulsar.

## Tareas

- **T-01** `AuthService` y `AuthUser.fromMap`: sesión actual, inicio, registro y cierre contra Supabase, con sus errores. · CA-1, CA-2, CA-5, CA-7, CA-8 · depende de: ninguna
  - Prueba: `flutter analyze` sin errores. Las demás tareas lo prueban en la app.
- **T-02** `StartScreen` en `/` y la tabla de rutas de `main.dart`. · CA-6 · depende de: T-01
  - Prueba: inicia sesión, cierra la app sin cerrar sesión y vuélvela a abrir: entra directo a Eventos.
- **T-03** Inicio de sesión real en `LoginScreen` y `LoginPage`, sin accesos rápidos. · CA-1, CA-2, CA-4, CA-5 · depende de: T-02
  - Prueba: con un administrador ves Eventos y "Crear evento"; con un colaborador no ves "Crear evento"; con una contraseña mala ves el error; sin internet ves "No se pudo conectar".
- **T-04** Registro en `RegisterScreen` y `RegisterPage`. · CA-7, CA-8 · depende de: T-02
  - Prueba: crea una cuenta nueva y ves Eventos vacío con el nombre de tu organización; en el dashboard aparecen la cuenta, la organización y el miembro `administrator`. Repite con el mismo correo y ves "Ya existe una cuenta con ese correo".
- **T-05** Cerrar sesión de verdad desde Eventos. · CA-3 · depende de: T-03
  - Prueba: cierra sesión, confirma y ves el inicio de sesión; al cerrar y abrir la app sigues en el inicio de sesión.

## Preguntas abiertas

- Con RLS diferido y los `grant` a `anon` de la migración inicial, el registro puede insertar la organización y el miembro aunque Supabase pida confirmar el correo. Si se activa RLS, hay que mover ese insert a un trigger sobre `auth.users`.
- `members.user_id` no tiene llave foránea a `auth.users(id)`. Se puede agregar en una migración nueva cuando el conjunto de datos de referencia use cuentas reales.

## Historial

- 0.1.0 · 2026-12-01 · Primera versión.
