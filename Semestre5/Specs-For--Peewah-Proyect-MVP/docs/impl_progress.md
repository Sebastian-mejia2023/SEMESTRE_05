# Avance de la implementación · Recomendador de Eventos para Peewah

Actualizado: 2026-12-02 · Hechas: 33 de 33

Lo escribe la skill `sdd-tecnicas` (tareas nuevas, `[ ]`) y lo marca la skill `sdd-implementar` (`[x]`). Una tarea se marca cuando pasa `flutter analyze` sin errores. La prueba a mano la haces tú: si falla, desmárcala y vuelve a pedirla.

## TS-01 · Registrarse, iniciar y cerrar sesión

- [x] **T-01** `AuthService` y `AuthUser.fromMap`: sesión actual, inicio, registro y cierre contra Supabase, con sus errores · CA-1, CA-2, CA-5, CA-7, CA-8 · depende de: ninguna
  - Hecha: 2026-12-01
  - Archivos: `lib/services/auth_service.dart` (nuevo), `lib/utils/auth_messages.dart` (nuevo), `lib/models/auth_user.dart`
  - Notas: `supabase_flutter` exporta otra clase `AuthUser`: se importa con `hide AuthUser`.
- [x] **T-02** `StartScreen` en `/` y la tabla de rutas de `main.dart` · CA-6 · depende de: T-01
  - Hecha: 2026-12-01
  - Archivos: `lib/screens/start_screen.dart` (nuevo), `lib/main.dart`
  - Notas: Si falla la conexión al abrir, va al inicio de sesión.
- [x] **T-03** Inicio de sesión real en `LoginScreen` y `LoginPage`, sin accesos rápidos · CA-1, CA-2, CA-4, CA-5 · depende de: T-02
  - Hecha: 2026-12-01
  - Archivos: `lib/screens/login_screen.dart`, `lib/pages/login_page.dart`, `test/widget_test.dart`
  - Notas: El enlace "Crear cuenta" va en un `Wrap` para no desbordarse en 360 px.
- [x] **T-04** Registro en `RegisterScreen` y `RegisterPage` · CA-7, CA-8 · depende de: T-02
  - Hecha: 2026-12-01
  - Archivos: `lib/screens/register_screen.dart` (nuevo), `lib/pages/register_page.dart` (nuevo)
  - Notas: Con *Confirm email* activo sigue el flujo A7.
- [x] **T-05** Cerrar sesión de verdad desde Eventos · CA-3 · depende de: T-03
  - Hecha: 2026-12-01
  - Archivos: `lib/screens/events_screen.dart`, `lib/screens/event_detail_screen.dart`
  - Notas: También cierra sesión desde el detalle del evento, que ya tenía el diálogo.

## TS-09 · Foto de perfil

- [x] **T-06** Migración de `avatar_path`, bucket y policies; `userId` y `avatarPath` en `AuthUser` · CA-2 · depende de: T-01
  - Hecha: 2026-12-01
  - Archivos: `supabase/migrations/20261202040000_avatars_storage.sql` (nuevo), `lib/models/auth_user.dart`, `lib/services/auth_service.dart`, `test/helpers/test_users.dart`
  - Notas: Falta aplicar la migración con `supabase db push`. Hasta entonces el inicio de sesión falla, porque el `select` de `members` pide `avatar_path`.
- [x] **T-07** `ProfileService`: galería, subida y URL pública · CA-1, CA-4, CA-5 · depende de: T-06
  - Hecha: 2026-12-01
  - Archivos: `lib/services/profile_service.dart` (nuevo), `pubspec.yaml`, `ios/Runner/Info.plist`, `macos/Runner/*.entitlements`
  - Notas: Paquete nativo nuevo: detener la app y volver a correrla.
- [x] **T-08** `MemberAvatar`, `ProfileScreen`, ruta `/perfil` y botón "Mi perfil" en Eventos · CA-3 · depende de: T-07
  - Hecha: 2026-12-01
  - Archivos: `lib/components/member_avatar.dart` (nuevo), `lib/screens/profile_screen.dart` (nuevo), `lib/screens/events_screen.dart`, `lib/main.dart`
  - Notas: Nada.
- [x] **T-09** "Cambiar foto": escoger, subir, mostrar y los errores · CA-1, CA-2, CA-4, CA-5 · depende de: T-08
  - Hecha: 2026-12-01
  - Archivos: `lib/screens/profile_screen.dart`
  - Notas: Las fotos viejas se quedan en el bucket.

## TS-02 · Consultar eventos anteriores

- [x] **T-10** `Event.fromMap`, `EventCodes` y `EventsService.fetchEvents` · CA-1, CA-2, CA-5 · depende de: T-01
  - Hecha: 2026-12-02
  - Archivos: `lib/models/event.dart`, `lib/services/events_service.dart` (nuevo)
  - Notas: `suggested_content` y `final_content` se leen como arreglo JSON de textos (o un elemento por línea).
- [x] **T-11** `EventsScreen` y `EventsPage` cargan desde el servicio, con carga, vacío, error y reintentar; sale `mockEvents` · CA-1, CA-4, CA-7, CA-8 · depende de: T-10
  - Hecha: 2026-12-02
  - Archivos: `lib/screens/events_screen.dart`, `lib/pages/events_page.dart`
  - Notas: Sale el aviso de datos simulados de la lista. Los eventos creados en el asistente siguen en memoria hasta F-03.

## TS-07 · Consultar, editar y eliminar un evento

- [x] **T-12** `fetchEvent`, `updateEvent` y `deleteEvent` en `EventsService` · CA-3, CA-5 · depende de: T-10
  - Hecha: 2026-12-02
  - Archivos: `lib/services/events_service.dart`
  - Notas: `updateEvent` busca el `category_id` por nombre de categoría.
- [x] **T-13** `EventDetailScreen` recarga el evento, y edita y elimina contra Supabase · CA-1, CA-2, CA-3, CA-4, CA-5 · depende de: T-11, T-12
  - Hecha: 2026-12-02
  - Archivos: `lib/screens/event_detail_screen.dart`
  - Notas: Si el evento todavía no está en Supabase (creado en memoria), el detalle muestra el que llegó de la lista.
- [x] **T-14** `AGENTS.md` y tests de eventos con un servicio falso · depende de: T-13
  - Hecha: 2026-12-02
  - Archivos: `AGENTS.md`, `test/helpers/fake_events_service.dart` (nuevo), `test/features/events/crud_events_flow_test.dart`
  - Notas: Nada.

## TS-03 · Describir el evento

- [x] **T-15** `EventDraft` y `EventsService.createEvent` · CA-1, CA-5 · depende de: T-10
  - Hecha: 2026-12-02
  - Archivos: lib/models/event.dart, lib/services/events_service.dart
  - Notas: `EventDraft`; ids de recomendación, bloque y `baseEventId` en el modelo; `eventColumns` los pide.
- [x] **T-16** `NewEventScreen` y `NewEventPage` guardan el evento al pulsar "Siguiente", con "Guardando…", error que conserva los datos y reintento, y actualizan la misma fila si se vuelve del paso 2 · CA-1 a CA-9 · depende de: T-15
  - Hecha: 2026-12-02
  - Archivos: lib/screens/new_event_screen.dart, lib/pages/new_event_page.dart, lib/screens/events_screen.dart, lib/screens/event_detail_screen.dart
  - Notas: Al volver del paso 2 actualiza la misma fila con `updateEvent`. Tras la crítica: `_regeneratePending`, mensajes por tipo de error, asistentes que siguen al evento base y `updateEvent(user, event)` con filtro de organización.
- [x] **T-17** Pruebas de F-03 con un servicio falso · CA-1, CA-2, CA-4 a CA-9 (CA-3 a mano) · depende de: T-16
  - Hecha: 2026-12-02
  - Archivos: test/features/events/describe_event_test.dart (nuevo), test/helpers/fake_events_service.dart
  - Notas: Nada.

## TS-04 · Bloques sugeridos

- [x] **T-18** `RecommendationSuggestions` y `RecommendationsService.generate` con búsqueda de similares, configuración típica y guardado `pending` · CA-1, CA-2, CA-3, CA-5, CA-8 · depende de: T-15
  - Hecha: 2026-12-02
  - Archivos: lib/services/recommendations_service.dart (nuevo), lib/models/event.dart
  - Notas: Sin similares usa el evento típico; necesita el seed de típicos para probarse a mano.
- [x] **T-19** `RecommendationsService.saveDecision` · CA-4, CA-6 · depende de: T-18
  - Hecha: 2026-12-02
  - Archivos: lib/services/recommendations_service.dart
  - Notas: `saveDecision(block, user)`: el bloque ya trae la decisión. Tras la crítica: verifica que actualizó una fila; `generate` recibe el usuario y valida la organización.
- [x] **T-20** `RecommendationScreen` y `RecommendationPage` cargan desde el servicio, con carga, vacío, error, reintento y aviso típico; cada decisión se guarda; salen `searchDelay` y `suggestBlocks` · CA-1 a CA-11 · depende de: T-16, T-19
  - Hecha: 2026-12-02
  - Archivos: lib/screens/recommendation_screen.dart, lib/pages/recommendation_page.dart
  - Notas: `history` solo se pasa al paso 3. `searchDelay` y `suggestBlocks` salieron de lib/data/mock_recommendations.dart, que solo conserva `suggestDates` de F-05. Tras la crítica: rollback por bloque y no se avanza con guardados pendientes.
- [x] **T-21** Pruebas de F-04 con un servicio falso · CA-1 a CA-5 y CA-8 a CA-11 (CA-6 depende de F-06/F-07; CA-7 a mano) · depende de: T-20
  - Hecha: 2026-12-02
  - Archivos: test/features/events/recommendation_test.dart, test/helpers/fake_recommendations_service.dart (nuevo)
  - Notas: Nada.

## TS-05 · Fechas sugeridas

- [x] **T-22** `SuggestedDate.id`, seed de fechas típicas y `SuggestedDatesService.suggest` con búsqueda de la fuente, curva típica, ajuste a hoy y guardado `pending` · CA-1, CA-2, CA-5, CA-6, CA-8 · depende de: T-18
  - Hecha: 2026-12-02
  - Archivos: lib/models/event.dart, lib/services/events_service.dart, lib/services/suggested_dates_service.dart (nuevo), supabase/seed.sql
  - Notas: `SuggestedDate.reject()` ahora sí deja `daysBeforeFinal` en nulo (antes `copyWith(null)` no lo cambiaba). Hay que volver a correr el seed: agrega la recomendación con fechas 30/14/7/1 a cada evento típico. Tras la crítica: `planDates` (pública, con pruebas), reajuste a hoy de la apertura pendiente si se acercó la fecha, y filtro por la organización del usuario.
- [x] **T-23** `SuggestedDatesService.saveDecision` · CA-3, CA-4, CA-7 · depende de: T-22
  - Hecha: 2026-12-02
  - Archivos: lib/services/suggested_dates_service.dart
  - Notas: Comprueba la organización con `suggested_dates → recommendations → events` antes de escribir.
- [x] **T-24** `TemporalityScreen` y `TemporalityPage` cargan desde el servicio, con carga, vacío, error, reintento y aviso "de la categoría"; cada decisión se guarda y valida; sale `mock_recommendations.dart` y el `history` del paso 3 · CA-1 a CA-8 · depende de: T-23
  - Hecha: 2026-12-02
  - Archivos: lib/screens/temporality_screen.dart, lib/pages/temporality_page.dart, lib/screens/recommendation_screen.dart, lib/screens/new_event_screen.dart, lib/screens/events_screen.dart, lib/screens/event_detail_screen.dart, lib/data/mock_recommendations.dart (borrado), docs/specs/F-05-fechas-sugeridas.md
  - Notas: Las cuatro Screens de F-02 a F-04 solo reciben y pasan `suggestedDatesService` (y `RecommendationScreen` el `EventsService` para F-06); avisar a Juan y Daniel. Nueva validación: un recordatorio con más días que la apertura no se guarda. Tras la crítica: no se avanza con fechas pendientes, un evento para hoy abre hoy, "Salir sin guardar" en el paso 3 y aviso "Escribe un número de días".
- [x] **T-25** Pruebas de F-05 con un servicio falso · CA-1 a CA-8 · depende de: T-24
  - Hecha: 2026-12-02
  - Archivos: test/helpers/fake_suggested_dates_service.dart (nuevo), test/features/events/temporality_and_confirmation_test.dart, test/features/events/recommendation_test.dart, test/features/events/crud_events_flow_test.dart
  - Notas: 55 pruebas pasan. Tras la crítica: pruebas de fechas pendientes, evento para hoy, salir desde el paso 3, texto no numérico y `planDates`.

## TS-06 · Confirmar y guardar el evento

- [x] **T-26** `EventsService.discardEvent`; "Salir sin guardar" borra el evento en configuración; atrás vuelve al paso 3 · CA-3, CA-4 · depende de: T-24
  - Hecha: 2026-12-02
  - Archivos: lib/services/events_service.dart, lib/screens/confirm_event_screen.dart
  - Notas: `discardEvent` solo borra eventos de la organización que siguen en `configuring`. Si el borrado falla, igual se sale. La flecha atrás ya no pregunta: vuelve al paso 3.
- [x] **T-27** `EventsService.completeDetails`, `EventTask.responsibleId` y campos para lo que falte en el resumen (opción A) · CA-1 · depende de: T-26
  - Hecha: 2026-12-02
  - Archivos: lib/models/event.dart, lib/services/events_service.dart, lib/components/missing_details_inputs.dart (nuevo), lib/pages/confirm_event_page.dart, lib/screens/confirm_event_screen.dart
  - Notas: Opción A aprobada. Se busca por nombre (sin mayúsculas ni espacios de los lados) en el origen de fecha más reciente del bloque. El responsable solo se copia si es de la organización.
- [x] **T-28** `EventsService.confirmEvent`; "Confirmar evento" guarda filas y estado, con "Guardando evento…", error y reintento · CA-1, CA-2, CA-6 · depende de: T-27
  - Hecha: 2026-12-02
  - Archivos: lib/services/events_service.dart, lib/screens/confirm_event_screen.dart, lib/pages/confirm_event_page.dart, lib/screens/temporality_screen.dart
  - Notas: Borra y vuelve a insertar las filas antes de cambiar el estado, así un reintento no duplica. Con esto F-04 CA-6 ya se puede probar a mano. Tras la crítica: un reintento con el evento ya `configured` lo devuelve; si falla la lectura final se devuelve como configurado; orígenes desempatados por `created_at`; el resumen oculta los recordatorios rechazados.
- [x] **T-29** Pruebas de F-06 con el servicio de eventos falso · CA-1 a CA-4 y CA-6 (CA-5 a mano) · depende de: T-28
  - Hecha: 2026-12-02
  - Archivos: test/helpers/fake_events_service.dart, test/features/events/temporality_and_confirmation_test.dart, test/features/events/recommendation_test.dart
  - Notas: 59 pruebas pasan. CA-5 (15 minutos) se mide a mano. Tras la crítica: CA-3 vuelve hasta el paso 2, cambia una decisión y revisa el resumen.

## TS-08 · Enviar recordatorios por correo

- [x] **T-30** `flutter pub add emailjs`, llaves en `env.example.json` y `EmailService` · CA-1, CA-4 · depende de: ninguna
  - Hecha: 2026-12-02
  - Archivos: pubspec.yaml, env.example.json, lib/services/email_service.dart (nuevo)
  - Notas: `emailjs` se agregó a mano al `pubspec.yaml`. Trae `shared_preferences` (nativo): detener la app y volver a correrla. Las llaves van en `env.json`; sin ellas el envío avisa "El envío de correos no está configurado".
- [x] **T-31** `Reminder` y `RemindersService` con `fetchReminders` y `send` · CA-1 a CA-6 · depende de: T-30, T-28
  - Hecha: 2026-12-02
  - Archivos: lib/models/reminder.dart (nuevo), lib/services/reminders_service.dart (nuevo)
  - Notas: Reserva el envío en `reminder_sends` antes de enviar (única por recordatorio); si no sale ningún correo, borra la reserva. Una reserva que quedó en `pending` se muestra como "Envío interrumpido". Tras la crítica: cualquier falla antes del primer correo borra la reserva; `remindersFromRow` sale a una función pública.
- [x] **T-32** `RemindersScreen`, `RemindersPage`, `ReminderCard`, ruta `/recordatorios` y botón "Recordatorios" en el detalle · CA-1 a CA-7 · depende de: T-31
  - Hecha: 2026-12-02
  - Archivos: lib/components/reminder_card.dart (nuevo), lib/pages/reminders_page.dart (nuevo), lib/screens/reminders_screen.dart (nuevo), lib/main.dart, lib/pages/event_detail_page.dart, lib/screens/event_detail_screen.dart
  - Notas: Botón "Recordatorios" solo en eventos configurados; ruta `/recordatorios` con `RemindersArgs`. Tras la crítica: "1 enviado"/"1 fallido" en singular; `RemindersService` opcional en el detalle y en `RemindersArgs`.
- [x] **T-33** Pruebas de F-08 con un servicio falso · CA-1 a CA-7 · depende de: T-32
  - Hecha: 2026-12-02
  - Archivos: test/helpers/fake_reminders_service.dart (nuevo), test/features/events/reminders_test.dart (nuevo)
  - Notas: 72 pruebas pasan. CA-2 (rechazados fuera) lo hace el filtro de `fetchReminders` y se prueba a mano. Tras la crítica: prueba de CA-2 con `remindersFromRow`.
