---
id: TS-08
titulo: Enviar recordatorios por correo
version: 0.2.1
fecha: 2026-12-02
estado: implementada
funcional: F-08 0.3.1
---

# TS-08 · Enviar recordatorios por correo

## Resumen

Desde el detalle de un evento configurado, el botón "Recordatorios" abre `RemindersScreen`, que lista los recordatorios no rechazados del evento con su fecha y su estado. El día programado o después, el administrador ve "Enviar recordatorio". `RemindersService.send` reserva el envío en `reminder_sends`, llama a EmailJS una vez por inscrito a través de `EmailService` y guarda cuántos correos salieron y cuántos fallaron antes de mostrarlo (AD-10). Las llaves de EmailJS se leen de `env.json`, que git ignora (AD-04).

## Preparación

- **EmailJS (a mano, en emailjs.com):** crear un servicio de correo y una plantilla. La plantilla usa `{{to_email}}` como destinatario y `{{to_name}}`, `{{event_name}}`, `{{event_date}}` y `{{event_modality}}` en el texto. En *Account → Security → API Settings*, dejar el modo **Client-side** (el que viene por defecto): acepta envíos desde navegadores y apps móviles con solo la Public Key, que es como envía la app. Si en Android o escritorio el envío falla, probar el modo **Hybrid** sin exigir la Private Key. (EmailJS quitó la antigua opción de "aplicaciones que no son navegador".)
- **`app/env.json` (local, ignorado por git):** agregar `EMAILJS_PUBLIC_KEY`, `EMAILJS_SERVICE_ID` y `EMAILJS_TEMPLATE_ID`. La app se sigue corriendo con `--dart-define-from-file=env.json`. La private key de EmailJS no se usa: es un secreto y no puede ir dentro de la app (AD-04).
- **Supabase:** ninguna. `reminder_sends` ya existe en la migración inicial y es única por `suggested_date_id`.

## Piezas

- `pubspec.yaml` · **cambia** · `emailjs: ^4.0.0` (escrito a mano en el `pubspec.yaml`; `flutter analyze` lo descarga). Es el paquete oficial de EmailJS, el que permite la spine. Trae `shared_preferences`, que es nativo: después de agregarlo hay que detener la app y volver a correrla. (T-30)
- `app/env.example.json` · **cambia** · las tres llaves de EmailJS con valores de ejemplo. (T-30)
- `lib/services/email_service.dart` · **nueva** · servicio. Única pieza que habla con EmailJS (AD-02). (T-30)
  - `sendReminder({required String toEmail, required String toName, required Event event}) → Future<bool>`: llama a `emailjs.send` con las llaves de `String.fromEnvironment` y devuelve si salió. No reintenta (F-08 A2).
  - `isConfigured → bool`: falso si falta alguna llave.
- `lib/models/reminder.dart` · **nueva** · modelo. `Reminder`: `suggestedDateId`, `daysBefore`, `scheduledDate`, `status` (`ReminderStatus.pendiente`, `enviado`, `sinDestinatarios`, `interrumpido`), `emailsSent`, `emailsFailed`, `sentAt`, con `fromMap`, `copyWith` y `isDue(DateTime today)`. `interrumpido` es una reserva que quedó en `pending` (ver *Preguntas abiertas*): se muestra "Envío interrumpido" sin botón. (T-31)
- `lib/services/reminders_service.dart` · **nueva** · servicio. (T-31)
  - `fetchReminders(AuthUser user, Event event) → Future<List<Reminder>>`: lee las `suggested_dates` de tipo `reminder` y no rechazadas de la recomendación del evento, con su `reminder_sends`, solo si el evento es de la organización del usuario y está `configured` (AD-09). La fecha programada es `fecha del evento − final_days_before`. Ordenados por fecha.
  - `send(AuthUser user, Event event, Reminder reminder) → Future<Reminder>`:
    1. Rechaza con `noAccess` a quien no es administrador, con `notFound` lo que no es de su organización o no está `configured`, con `notDue` si todavía no llega el día y con `alreadySent` si ya tiene envío `sent` o `no_recipients`.
    2. Reserva el envío: inserta `reminder_sends` con `status = 'pending'`. Como `suggested_date_id` es único, dos pulsaciones a la vez no pueden enviar dos veces.
    3. Lee `registrations(attendee_name, email)` del evento. Sin inscritos: deja el envío en `no_recipients` y termina (A1).
    4. Por cada inscrito llama a `EmailService.sendReminder` y cuenta enviados y fallidos. Un correo que falla no detiene a los demás (A2).
    5. Si salió al menos uno, actualiza a `sent` con `emails_sent`, `emails_failed` y `sent_at`. Si no salió ninguno, borra la reserva para que el recordatorio siga pendiente y lanza `sendFailed`.
  - Los errores salen como `RemindersServiceException` con `noAccess`, `notFound`, `notDue`, `alreadySent`, `sendFailed`, `notConfigured`, `network` y `unknown`.
- `lib/components/reminder_card.dart` · **nueva** · componente `StatelessWidget`. Recibe el `Reminder`, `today`, `canSend`, `isSending`, `busy` (hay un envío en curso) y `onSend: Function()`, y dibuja la fecha, los días antes y el estado. (T-32)
- `lib/pages/reminders_page.dart` · **nueva** · Page. Recibe la lista, la carga, el error, el recordatorio que se está enviando, si el usuario es administrador y `onSend(Reminder)`, `onRetry()`. (T-32)
- `lib/screens/reminders_screen.dart` · **nueva** · Screen. Recibe `AuthUser`, `Event` y `RemindersService? service`. Dueña de la lista, de la carga y del envío. (T-32)
- `lib/main.dart` · **cambia** · ruta `/recordatorios` con `arguments` de tipo `RemindersArgs(user, event)`. (T-32)
- `lib/pages/event_detail_page.dart` · **cambia** · botón "Recordatorios" en la sección "Fechas de comunicación y recordatorios", solo si el evento está configurado. Avisa con `onOpenReminders`. (T-32)
- `lib/screens/event_detail_screen.dart` · **cambia** · `_openReminders()` abre `/recordatorios` con `Navigator.pushNamed`. Son los únicos cambios en F-07. (T-32)
- `test/helpers/fake_reminders_service.dart` · **nueva** · servicio falso en memoria. (T-33)
- `test/features/events/reminders_test.dart` · **nueva** · pruebas de F-08. (T-33)

## Estado

- `_RemindersScreenState`: `_loading`, `_loadError`, `_reminders`, `_sendingId` (el recordatorio que se está enviando, o nulo) y `_today`.
- `_load()` espera `fetchReminders` y, con `if (!mounted) return;`, pone la lista o el error.
- `_send(Reminder r)` no hace nada si `_sendingId` no es nulo. Si no, pone `_sendingId`, espera `send` y, con `if (!mounted) return;`, reemplaza ese recordatorio por el que devolvió el servicio. Con `sendFailed` o un error de red muestra un `SnackBar` y el recordatorio sigue pendiente.
- Qué ve cada recordatorio:
  - Antes del día: su fecha y "Programado", sin botón (A3, CA-5).
  - El día, sin enviar: "Pendiente de enviar" y el botón (CA-1).
  - Día pasado, sin enviar: "No enviado" y el botón (A4).
  - Enviado: "Enviado el <fecha> · <n> enviados · <m> fallidos", sin botón (CA-4, CA-6).
  - Sin destinatarios: "Sin destinatarios", sin botón (CA-3).
- El botón solo aparece si `user.isAdmin` (CA-7). Los rechazados no llegan a la lista (CA-2).

## Datos

- `suggested_dates`: `id`, `type = 'reminder'`, `decision <> 'rejected'`, `final_days_before`.
- `reminder_sends`: `suggested_date_id` (único), `status` (`pending`, `sent`, `no_recipients`), `emails_sent`, `emails_failed`, `sent_at`.
- `registrations`: `attendee_name`, `email` del evento.
- Parámetros de la plantilla: `to_email`, `to_name`, `event_name`, `event_date` (formato largo en español, con `date_formatters.dart`), `event_modality` (`EventModality.label`).

## Paquetes y plataformas

- `emailjs` · envío de correos sin servidor. No pide permisos nativos. En Android, la app ya necesita Internet para Supabase. La cuenta de EmailJS debe estar en modo **Client-side** (ver *Preparación*); si en Android o escritorio el envío falla, probar **Hybrid**.

## Errores

- Cargando: "Cargando recordatorios…". Error al cargar: "No se pudieron cargar los recordatorios" y "Reintentar".
- Enviando: el botón dice "Enviando…" y no se puede pulsar otra vez.
- Ningún correo salió: "No se pudo enviar el recordatorio. Intenta de nuevo." y el recordatorio sigue pendiente.
- Faltan las llaves de EmailJS: "El envío de correos no está configurado" y no se reserva nada.
- Sin recordatorios: "Este evento no tiene recordatorios".

## Tareas

- **T-30** `flutter pub add emailjs`, llaves en `env.example.json` y `EmailService`. · CA-1, CA-4 · depende de: ninguna
  - Prueba: `flutter analyze` sin errores. T-32 lo prueba en la app.
- **T-31** `Reminder` y `RemindersService` con `fetchReminders` y `send` (reserva, sin destinatarios, conteo de fallidos, liberación si no salió nada). · CA-1 a CA-6 · depende de: T-30, T-28
  - Prueba: `flutter analyze` sin errores. T-32 lo prueba en la app.
- **T-32** `RemindersScreen`, `RemindersPage`, `ReminderCard`, ruta `/recordatorios` y botón "Recordatorios" en el detalle. · CA-1 a CA-7 · depende de: T-31
  - Prueba: confirma un evento con un recordatorio para hoy (evento dentro de 7 días y recordatorio a 7) e inscribe tu correo en `registrations`. Abre "Recordatorios", pulsa "Enviar recordatorio": llega el correo, el recordatorio queda "Enviado · 1 enviados · 0 fallidos" y el botón desaparece. Sal y vuelve a entrar: sigue así. Con otro evento sin inscritos queda "Sin destinatarios". Un recordatorio de dentro de 3 días no tiene botón. Con un colaborador no ves el botón.
- **T-33** Pruebas de F-08 con un servicio falso. · CA-1 a CA-7 · depende de: T-32
  - Prueba: `flutter test` pasa.

## Preguntas abiertas

- ¿El texto del correo cambia según el tipo de evento? (viene de F-08). Por ahora, una sola plantilla.
- EmailJS gratis tiene un límite de correos al mes. Un evento de 500 inscritos lo puede agotar en un recordatorio.
- Si la app se cierra a mitad de un envío, la reserva queda en `pending` con algunos correos ya enviados y el recordatorio no se puede volver a enviar desde la app. Para el MVP se acepta; se limpia a mano en Supabase.

## Historial

- 0.2.1 · 2026-12-02 · *Preparación* y *Paquetes y plataformas* dicen el modo de API de EmailJS (Client-side o Hybrid) en lugar de la opción de "aplicaciones que no son navegador", que EmailJS ya no tiene.
- 0.2.0 · 2026-12-02 · Tras la crítica: si falla algo antes de que salga cualquier correo, se borra la reserva y el recordatorio sigue pendiente; el filtro de rechazados sale a `RemindersService.remindersFromRow` (con prueba de CA-2); "1 enviado" / "1 fallido" en singular; `EventDetailScreen` y `RemindersArgs` aceptan un `RemindersService` opcional para las pruebas.
- 0.1.0 · 2026-12-02 · Primera versión.
