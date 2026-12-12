import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/models/reminder.dart';
import 'package:app/services/email_service.dart';

/// Por qué falló una operación con recordatorios.
enum RemindersError {
  noAccess,
  notFound,
  notDue,
  alreadySent,
  sendFailed,
  notConfigured,
  network,
  unknown,
}

/// Error de recordatorios que las Screens traducen a un texto.
class RemindersServiceException implements Exception {
  final RemindersError error;

  const RemindersServiceException(this.error);

  @override
  String toString() => 'RemindersServiceException($error)';
}

/// Lee los recordatorios de un evento y los envía por correo cuando el
/// administrador lo pide (F-08, AD-10). Habla con Supabase; el correo lo
/// manda `EmailService`.
class RemindersService {
  final SupabaseClient _client;
  final EmailService _email;

  RemindersService({SupabaseClient? client, EmailService? email})
    : _client = client ?? Supabase.instance.client,
      _email = email ?? const EmailService();

  /// Recordatorios no rechazados del evento, del más lejano al más cercano.
  /// Solo de eventos configurados de la organización del usuario (AD-09).
  Future<List<Reminder>> fetchReminders(AuthUser user, Event event) async {
    try {
      final row = await _client
          .from('events')
          .select(
            'event_date, recommendations(suggested_dates('
            'id, type, suggested_days_before, decision, final_days_before, '
            'reminder_sends(status, emails_sent, emails_failed, sent_at)))',
          )
          .eq('id', event.id)
          .eq('organization_id', user.organizationId)
          .eq('status', 'configured')
          .maybeSingle();
      if (row == null) {
        throw const RemindersServiceException(RemindersError.notFound);
      }
      return remindersFromRow(row);
    } catch (e) {
      throw _translate(e);
    }
  }

  /// Convierte la fila de `events` (con su recomendación y sus fechas) en
  /// los recordatorios que se muestran. Un recordatorio rechazado en F-05 no
  /// tiene botón ni se envía, así que no se incluye (CA-2). No habla con
  /// Supabase, así que se puede probar.
  static List<Reminder> remindersFromRow(Map<String, dynamic> row) {
    final eventDate = DateTime.parse(row['event_date'] as String);
    final recommendation = EventCodes.rows(row['recommendations']).firstOrNull;
    return [
      for (final date in EventCodes.rows(recommendation?['suggested_dates']))
        if (date['type'] == 'reminder' && date['decision'] != 'rejected')
          Reminder.fromMap(date, eventDate),
    ]..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
  }

  /// Envía el recordatorio a cada inscrito y devuelve cómo quedó.
  ///
  /// Primero reserva el envío en `reminder_sends` (una fila por
  /// recordatorio): si dos pulsaciones llegan a la vez, la segunda choca con
  /// la primera y no se envía dos veces. Si no sale ningún correo, se borra
  /// la reserva y el recordatorio sigue pendiente.
  Future<Reminder> send(
    AuthUser user,
    Event event,
    Reminder reminder, {
    DateTime? now,
  }) async {
    if (!user.isAdmin) {
      throw const RemindersServiceException(RemindersError.noAccess);
    }
    if (!_email.isConfigured) {
      throw const RemindersServiceException(RemindersError.notConfigured);
    }

    // Se vuelve a leer de la base para no fiarse de lo que había en pantalla.
    final current = (await fetchReminders(user, event))
        .where((r) => r.suggestedDateId == reminder.suggestedDateId)
        .firstOrNull;
    if (current == null) {
      throw const RemindersServiceException(RemindersError.notFound);
    }
    if (current.status != ReminderStatus.pendiente) {
      throw const RemindersServiceException(RemindersError.alreadySent);
    }
    if (!current.isDue(now ?? DateTime.now())) {
      throw const RemindersServiceException(RemindersError.notDue);
    }

    try {
      await _client.from('reminder_sends').insert({
        'suggested_date_id': current.suggestedDateId,
        'status': 'pending',
      });
    } on PostgrestException catch (e) {
      // 23505: ya hay una fila para este recordatorio.
      if (e.code == '23505') {
        throw const RemindersServiceException(RemindersError.alreadySent);
      }
      throw _translate(e);
    } catch (e) {
      throw _translate(e);
    }

    // Correos que ya salieron. Mientras sea cero, cualquier falla libera la
    // reserva para que el recordatorio siga pendiente y se pueda reintentar.
    var sent = 0;
    try {
      final registrations = await _client
          .from('registrations')
          .select('attendee_name, email')
          .eq('event_id', event.id);
      final sentAt = DateTime.now().toUtc();

      if (registrations.isEmpty) {
        await _finish(current, 'no_recipients', 0, 0, sentAt);
        return current.copyWith(
          status: ReminderStatus.sinDestinatarios,
          sentAt: sentAt.toLocal(),
        );
      }

      // Un correo por inscrito; uno que falla no detiene a los demás (A2).
      var failed = 0;
      for (final registration in registrations) {
        final ok = await _email.sendReminder(
          toEmail: registration['email'] as String,
          toName: registration['attendee_name'] as String,
          event: event,
        );
        if (ok) {
          sent++;
        } else {
          failed++;
        }
      }

      if (sent == 0) {
        throw const RemindersServiceException(RemindersError.sendFailed);
      }

      await _finish(current, 'sent', sent, failed, sentAt);
      return current.copyWith(
        status: ReminderStatus.enviado,
        emailsSent: sent,
        emailsFailed: failed,
        sentAt: sentAt.toLocal(),
      );
    } catch (e) {
      if (sent == 0) await _release(current);
      throw _translate(e);
    }
  }

  /// Borra la reserva de un envío del que no salió ningún correo. Si el
  /// borrado también falla, el recordatorio queda como "Envío interrumpido".
  Future<void> _release(Reminder reminder) async {
    try {
      await _client
          .from('reminder_sends')
          .delete()
          .eq('suggested_date_id', reminder.suggestedDateId);
    } catch (_) {
      // Se deja así: no hay nada más que hacer sin conexión.
    }
  }

  /// Guarda el resultado del envío antes de mostrarlo (AD-10).
  Future<void> _finish(
    Reminder reminder,
    String status,
    int sent,
    int failed,
    DateTime sentAt,
  ) async {
    await _client
        .from('reminder_sends')
        .update({
          'status': status,
          'emails_sent': sent,
          'emails_failed': failed,
          'sent_at': sentAt.toIso8601String(),
        })
        .eq('suggested_date_id', reminder.suggestedDateId);
  }

  RemindersServiceException _translate(Object error) {
    if (error is RemindersServiceException) return error;
    if (error is PostgrestException) {
      return const RemindersServiceException(RemindersError.unknown);
    }
    return const RemindersServiceException(RemindersError.network);
  }
}
