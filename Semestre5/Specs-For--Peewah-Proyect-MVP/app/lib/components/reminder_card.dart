import 'package:flutter/material.dart';

import 'package:app/components/primary_button.dart';
import 'package:app/components/status_badge.dart';
import 'package:app/models/reminder.dart';
import 'package:app/theme/app_colors.dart';
import 'package:app/utils/date_formatters.dart';

/// Tarjeta de un recordatorio con su fecha, su estado y, si se puede
/// enviar, el botón "Enviar recordatorio" (F-08).
class ReminderCard extends StatelessWidget {
  final int index;
  final Reminder reminder;
  final DateTime today;

  /// Verdadero si la persona es administradora: solo ella ve el botón (CA-7).
  final bool canSend;

  /// Verdadero mientras se envía este recordatorio.
  final bool isSending;

  /// Verdadero mientras se envía cualquier recordatorio: los demás botones
  /// tampoco se pueden pulsar.
  final bool busy;
  final void Function() onSend;

  const ReminderCard({
    super.key,
    required this.index,
    required this.reminder,
    required this.today,
    required this.canSend,
    required this.isSending,
    required this.busy,
    required this.onSend,
  });

  bool get _isToday {
    final day = DateTime(today.year, today.month, today.day);
    return reminder.scheduledDate == day;
  }

  /// Texto del estado, según F-08: programado, pendiente de enviar, no
  /// enviado, enviado o sin destinatarios.
  String get _statusText => switch (reminder.status) {
    ReminderStatus.enviado =>
      'Enviado el ${formatLongDate(reminder.sentAt ?? reminder.scheduledDate)} · '
          '${_count(reminder.emailsSent, 'enviado')} · '
          '${_count(reminder.emailsFailed, 'fallido')}',
    ReminderStatus.sinDestinatarios => 'Sin destinatarios',
    ReminderStatus.interrumpido => 'Envío interrumpido',
    ReminderStatus.pendiente when !reminder.isDue(today) => 'Programado',
    ReminderStatus.pendiente when _isToday => 'Pendiente de enviar',
    ReminderStatus.pendiente => 'No enviado',
  };

  /// "1 enviado", "9 enviados".
  static String _count(int n, String word) => n == 1 ? '1 $word' : '$n ${word}s';

  bool get _showButton =>
      canSend &&
      reminder.status == ReminderStatus.pendiente &&
      reminder.isDue(today);

  @override
  Widget build(BuildContext context) {
    final done =
        reminder.status == ReminderStatus.enviado ||
        reminder.status == ReminderStatus.sinDestinatarios;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Recordatorio ${index + 1} · ${formatDaysBefore(reminder.daysBefore)}',
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                key: ValueKey('reminder_status_$index'),
                label: switch (reminder.status) {
                  ReminderStatus.enviado => 'Enviado',
                  ReminderStatus.sinDestinatarios => 'Sin destinatarios',
                  ReminderStatus.interrumpido => 'Interrumpido',
                  ReminderStatus.pendiente => 'Pendiente',
                },
                filled: done,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Fecha programada: ${formatLongDate(reminder.scheduledDate)}',
            style: const TextStyle(color: AppColors.gray600, fontSize: 12.5),
          ),
          const SizedBox(height: 4),
          Text(
            _statusText,
            key: ValueKey('reminder_status_text_$index'),
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_showButton) ...[
            const SizedBox(height: 12),
            PrimaryButton(
              buttonKey: Key('send_reminder_$index'),
              label: isSending ? 'Enviando…' : 'Enviar recordatorio',
              icon: Icons.send_rounded,
              // F-08 pide que el botón diga "Enviando…" mientras envía, así
              // que no se usa el indicador de carga del botón.
              onPressed: busy ? null : onSend,
            ),
          ],
        ],
      ),
    );
  }
}
