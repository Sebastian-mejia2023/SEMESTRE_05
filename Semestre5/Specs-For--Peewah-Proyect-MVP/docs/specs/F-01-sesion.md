---
id: F-01
titulo: Registrarse, iniciar y cerrar sesión
version: 0.2.0
fecha: 2026-12-01
estado: implementada
autores: [Juan Felipe Castro Reyes]
requisitos: [RF-01, RF-16, RNF-04]
depende_de: []
---

# F-01 · Registrarse, iniciar y cerrar sesión

## Objetivo

Administradores y colaboradores entran a la app con su cuenta y quedan dentro de su organización; una organización nueva puede crear su cuenta desde la app, y al salir nadie más puede ver los datos desde ese dispositivo.

## Flujo principal

1. El usuario abre la app sin sesión y ve el inicio de sesión.
2. Escribe su correo y su contraseña y elige "Iniciar sesión".
3. El sistema valida las credenciales y busca el miembro y la organización de esa cuenta.
4. El sistema muestra la lista de eventos de la organización del usuario (F-02).

## Flujos alternos

- **A1 · Credenciales incorrectas:** el sistema muestra "Correo o contraseña incorrectos" y el usuario sigue en el inicio de sesión.
- **A2 · Cerrar sesión:** desde la lista de eventos, el usuario elige "Cerrar sesión" y lo confirma; el sistema termina la sesión y vuelve al inicio de sesión.
- **A3 · Sesión guardada:** si el usuario no cerró sesión, al volver a abrir la app entra directo a la lista de eventos, sin escribir sus datos.
- **A4 · Registrarse:** desde el inicio de sesión, el usuario elige "Crear cuenta", escribe su nombre, el nombre de su organización, su correo y una contraseña, y elige "Crear cuenta". El sistema crea la cuenta, la organización y el miembro con rol administrador, y muestra la lista de eventos de esa organización, vacía.
- **A5 · Correo ya registrado:** al registrarse con un correo que ya tiene cuenta, el sistema muestra "Ya existe una cuenta con ese correo" y conserva los datos escritos.
- **A6 · Cuenta sin organización:** si las credenciales son correctas pero la cuenta no tiene miembro, el sistema muestra "Tu cuenta no pertenece a ninguna organización", cierra la sesión y sigue en el inicio de sesión.
- **A7 · Confirmación de correo:** si el proyecto pide confirmar el correo, al registrarse el sistema muestra "Te enviamos un correo para confirmar tu cuenta" y vuelve al inicio de sesión.

## Reglas

- Sin sesión, el usuario solo puede ver el inicio de sesión y el registro.
- Cada usuario pertenece a una sola organización y tiene un rol: administrador o colaborador.
- El rol decide qué puede hacer: solo el administrador configura eventos (F-03 a F-06).
- Quien se registra desde la app crea una organización nueva y queda como su administrador. Los colaboradores se cargan con el conjunto de datos de referencia.
- La contraseña tiene al menos 6 caracteres.

## Estados

- **Cargando:** "Iniciando sesión…" o "Creando cuenta…" mientras se espera a Supabase, con el botón deshabilitado. Al abrir la app, un indicador mientras se revisa si hay sesión guardada.
- **Vacío:** el inicio de sesión y el registro abren con los campos en blanco.
- **Error:** sin conexión, "No se pudo conectar. Revisa tu conexión" y los datos escritos se conservan.

## Datos

- Cuenta (Supabase Auth): correo y contraseña.
- Miembro: nombre, organización, rol (administrador o colaborador) y el uuid de su cuenta (AD-03).
- Organización: nombre.

## Criterios de aceptación

- **CA-1** Dado un administrador con cuenta, cuando escribe su correo y su contraseña correctos, entonces ve la lista de eventos de su organización.
- **CA-2** Dado un usuario, cuando escribe una contraseña incorrecta, entonces ve "Correo o contraseña incorrectos" y sigue en el inicio de sesión.
- **CA-3** Dado un usuario con sesión, cuando elige "Cerrar sesión", entonces vuelve al inicio de sesión y al abrir la app de nuevo no ve los eventos.
- **CA-4** Dado un colaborador con sesión, cuando entra a la app, entonces no ve la opción "Crear evento".
- **CA-5** Dado que no hay conexión, cuando el usuario elige "Iniciar sesión", entonces ve "No se pudo conectar. Revisa tu conexión".
- **CA-6** Dado un usuario que inició sesión y no la cerró, cuando cierra la app y la vuelve a abrir, entonces ve la lista de eventos de su organización sin escribir sus datos.
- **CA-7** Dado un visitante sin cuenta, cuando se registra con su nombre, el nombre de su organización, un correo nuevo y una contraseña válida, entonces ve la lista de eventos de su nueva organización y en Supabase quedan la cuenta, la organización y el miembro administrador.
- **CA-8** Dado un correo que ya tiene cuenta, cuando alguien se registra con él, entonces ve "Ya existe una cuenta con ese correo" y sigue en el registro con sus datos.

## Fuera de alcance

- Recuperar la contraseña.
- Pertenecer a más de una organización.
- Invitar colaboradores desde la app.

## Preguntas abiertas

- Ninguna por ahora.

## Historial

- 0.2.0 · 2026-12-01 · Entra el registro (A4, A5, A7, CA-7, CA-8, RF-16), que la rúbrica de la entrega final pide; la sesión guardada pasa a criterio (CA-6); se resuelve quién crea las cuentas (registro desde la app para administradores, colaboradores en los datos de referencia); A6 para cuentas sin miembro; CA-4 nombra el botón real, "Crear evento".
- 0.1.0 · 2026-11-06 · Primera versión.
