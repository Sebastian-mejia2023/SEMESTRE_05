import 'dart:async';

import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/models/reminder.dart';
import 'package:app/services/reminders_service.dart';

/// Servicio de recordatorios en memoria para probar F-08 sin Supabase ni
/// EmailJS.
class FakeRemindersService implements RemindersService {
  /// Recordatorios del evento, como los devolvería la base.
  final List<Reminder> reminders;

  /// Inscritos del evento.
  final int recipients;

  /// Cuántos de los correos fallan al enviar.
  final int failures;

  /// Si es verdadero, `fetchReminders` falla como sin conexión.
  bool failLoad;

  /// Si se entrega, `send` espera a que se complete: sirve para ver el
  /// estado "Enviando…".
  Completer<void>? sendGate;

  /// Ids de los recordatorios que se pidió enviar, en orden.
  final List<String> sentIds = [];

  FakeRemindersService(
    this.reminders, {
    this.recipients = 50,
    this.failures = 0,
    this.failLoad = false,
  });

  @override
  Future<List<Reminder>> fetchReminders(AuthUser user, Event event) async {
    if (failLoad) {
      throw const RemindersServiceException(RemindersError.network);
    }
    return List.of(reminders);
  }

  @override
  Future<Reminder> send(
    AuthUser user,
    Event event,
    Reminder reminder, {
    DateTime? now,
  }) async {
    if (!user.isAdmin) {
      throw const RemindersServiceException(RemindersError.noAccess);
    }
    if (sendGate != null) await sendGate!.future;
    sentIds.add(reminder.suggestedDateId);
    final index = reminders.indexWhere(
      (r) => r.suggestedDateId == reminder.suggestedDateId,
    );
    final Reminder updated;
    if (recipients == 0) {
      updated = reminder.copyWith(
        status: ReminderStatus.sinDestinatarios,
        sentAt: DateTime.now(),
      );
    } else if (failures >= recipients) {
      // Ningún correo salió: el recordatorio sigue pendiente.
      throw const RemindersServiceException(RemindersError.sendFailed);
    } else {
      updated = reminder.copyWith(
        status: ReminderStatus.enviado,
        emailsSent: recipients - failures,
        emailsFailed: failures,
        sentAt: DateTime.now(),
      );
    }
    if (index != -1) reminders[index] = updated;
    return updated;
  }
}
