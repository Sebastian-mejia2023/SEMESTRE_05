import 'package:flutter/material.dart';

import 'package:app/components/reminder_card.dart';
import 'package:app/components/secondary_button.dart';
import 'package:app/models/reminder.dart';
import 'package:app/theme/app_colors.dart';
import 'package:app/utils/date_formatters.dart';

/// Lista de recordatorios de un evento configurado (F-08). Solo dibuja y
/// avisa; la Screen guarda la lista y hace los envíos.
class RemindersPage extends StatelessWidget {
  final String eventName;
  final DateTime eventDate;
  final bool loading;
  final String? errorMessage;
  final List<Reminder> reminders;
  final DateTime today;
  final bool isAdmin;

  /// Id del recordatorio que se está enviando, o nulo.
  final String? sendingId;
  final void Function(Reminder reminder) onSend;
  final void Function() onRetry;

  const RemindersPage({
    super.key,
    required this.eventName,
    required this.eventDate,
    required this.loading,
    required this.errorMessage,
    required this.reminders,
    required this.today,
    required this.isAdmin,
    required this.sendingId,
    required this.onSend,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            children: [
              Text(
                eventName,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Evento el ${formatLongDate(eventDate)}',
                style: const TextStyle(color: AppColors.gray600, fontSize: 13),
              ),
              const SizedBox(height: 20),
              if (loading)
                const Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(strokeWidth: 2),
                      SizedBox(height: 14),
                      Text(
                        'Cargando recordatorios…',
                        style: TextStyle(
                          color: AppColors.gray600,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else if (errorMessage != null)
                Center(
                  child: Column(
                    children: [
                      Text(
                        errorMessage!,
                        key: const Key('reminders_error_text'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SecondaryButton(
                        buttonKey: const Key('reminders_retry_button'),
                        onPressed: onRetry,
                        icon: Icons.refresh_rounded,
                        label: 'Reintentar',
                      ),
                    ],
                  ),
                )
              else if (reminders.isEmpty)
                const Text(
                  'Este evento no tiene recordatorios',
                  style: TextStyle(color: AppColors.gray500, fontSize: 13),
                )
              else
                for (final (index, reminder) in reminders.indexed)
                  ReminderCard(
                    index: index,
                    reminder: reminder,
                    today: today,
                    canSend: isAdmin,
                    isSending: sendingId == reminder.suggestedDateId,
                    busy: sendingId != null,
                    onSend: () => onSend(reminder),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
