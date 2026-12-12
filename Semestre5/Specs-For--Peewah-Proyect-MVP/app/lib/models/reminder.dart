import 'package:app/models/event.dart';

/// En qué va el envío de un recordatorio (F-08).
enum ReminderStatus {
  /// Todavía no se envió.
  pendiente,

  /// Salió al menos un correo.
  enviado,

  /// El evento no tenía inscritos cuando se pidió el envío.
  sinDestinatarios,

  /// El envío empezó y no terminó (por ejemplo, se cerró la app a mitad).
  interrumpido,
}

/// Un recordatorio de un evento configurado: una fila de `suggested_dates`
/// de tipo `reminder` y, si ya se pidió el envío, su fila de
/// `reminder_sends`.
class Reminder {
  final String suggestedDateId;
  final int daysBefore;
  final DateTime scheduledDate;
  final ReminderStatus status;
  final int emailsSent;
  final int emailsFailed;
  final DateTime? sentAt;

  const Reminder({
    required this.suggestedDateId,
    required this.daysBefore,
    required this.scheduledDate,
    this.status = ReminderStatus.pendiente,
    this.emailsSent = 0,
    this.emailsFailed = 0,
    this.sentAt,
  });

  /// Lee una fila de `suggested_dates` con su `reminder_sends`. La fecha
  /// programada es la fecha del evento menos los días que quedaron.
  factory Reminder.fromMap(Map<String, dynamic> map, DateTime eventDate) {
    final date = SuggestedDate.fromMap(map);
    final days = date.currentDaysBefore ?? date.daysBeforeSuggested;
    final send = EventCodes.rows(map['reminder_sends']).firstOrNull;
    final sentAt = send?['sent_at'] as String?;
    return Reminder(
      suggestedDateId: map['id'] as String,
      daysBefore: days,
      scheduledDate: DateTime(
        eventDate.year,
        eventDate.month,
        eventDate.day,
      ).subtract(Duration(days: days)),
      status: switch (send?['status']) {
        'sent' => ReminderStatus.enviado,
        'no_recipients' => ReminderStatus.sinDestinatarios,
        'pending' => ReminderStatus.interrumpido,
        _ => ReminderStatus.pendiente,
      },
      emailsSent: send?['emails_sent'] as int? ?? 0,
      emailsFailed: send?['emails_failed'] as int? ?? 0,
      sentAt: sentAt == null ? null : DateTime.parse(sentAt).toLocal(),
    );
  }

  /// Verdadero si ya llegó el día programado (o pasó).
  bool isDue(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    return !scheduledDate.isAfter(day);
  }

  Reminder copyWith({
    ReminderStatus? status,
    int? emailsSent,
    int? emailsFailed,
    DateTime? sentAt,
  }) {
    return Reminder(
      suggestedDateId: suggestedDateId,
      daysBefore: daysBefore,
      scheduledDate: scheduledDate,
      status: status ?? this.status,
      emailsSent: emailsSent ?? this.emailsSent,
      emailsFailed: emailsFailed ?? this.emailsFailed,
      sentAt: sentAt ?? this.sentAt,
    );
  }
}
