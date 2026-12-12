import 'package:flutter/material.dart';

import 'package:app/components/missing_details_inputs.dart';
import 'package:app/components/primary_button.dart';
import 'package:app/components/recommendation_block_card.dart';
import 'package:app/components/secondary_button.dart';
import 'package:app/components/section_card.dart';
import 'package:app/components/status_badge.dart';
import 'package:app/components/suggested_date_card.dart';
import 'package:app/models/event.dart';
import 'package:app/theme/app_colors.dart';
import 'package:app/utils/date_formatters.dart';

/// Página presentacional del resumen de confirmación del evento (F-06).
class ConfirmEventPage extends StatelessWidget {
  final Event event;
  final bool isSaving;

  /// Verdadero mientras se buscan los datos de actividades y tareas.
  final bool loadingDetails;

  /// Posiciones de las actividades y tareas cuyos datos se piden aquí.
  final Set<int> askActivities;
  final Set<int> askTasks;

  /// Verdadero mientras alguna de ellas no tenga datos válidos.
  final bool hasMissingDetails;

  /// Error al guardar o aviso de que faltan datos.
  final String? saveError;
  final void Function(int index, int day, String? time) onActivityChanged;
  final void Function(int index, int? daysBeforeDue) onTaskChanged;
  final void Function() onConfirm;
  final void Function() onCancel;

  const ConfirmEventPage({
    super.key,
    required this.event,
    required this.isSaving,
    this.loadingDetails = false,
    this.askActivities = const {},
    this.askTasks = const {},
    this.hasMissingDetails = false,
    this.saveError,
    required this.onActivityChanged,
    required this.onTaskChanged,
    required this.onConfirm,
    required this.onCancel,
  });



  List<SuggestedDate> get _openings => [
    for (final date in event.recommendation.dates)
      if (date.type == SuggestedDateType.apertura) date,
  ];

  List<SuggestedDate> get _reminders => [
    for (final date in event.recommendation.dates)
      if (date.type == SuggestedDateType.recordatorio &&
          date.decision != RecommendationDecision.rechazado)
        date,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // El estado pasa a otra línea si el título ocupa todo el ancho.
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          const Text(
                            'Resumen de configuración',
                            style: TextStyle(
                              color: AppColors.black,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          StatusBadge(
                            label: event.status.label,
                            filled: event.status == EventStatus.configurado,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Revisa la configuración final antes de guardar el evento.',
                        style: TextStyle(
                          color: AppColors.gray600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SectionCard(
                        title: 'Características generales',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _InfoRow(label: 'Nombre', value: event.name),
                            _InfoRow(
                              label: 'Categoría',
                              value: event.category.label,
                            ),
                            _InfoRow(
                              label: 'Modalidad',
                              value: event.modality.label,
                            ),
                            _InfoRow(
                              label: 'Asistentes estimados',
                              value: '${event.estimatedAttendees}',
                            ),
                            _InfoRow(
                              label: 'Fecha del evento',
                              value: formatLongDate(event.date),
                            ),
                            if (event.baseEventName != null)
                              _InfoRow(
                                label: 'Basado en',
                                value: event.baseEventName!,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SectionCard(
                        title: 'Bloques operativos decididos',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final block in event.recommendation.blocks)
                              RecommendationBlockCard(block: block),
                          ],
                        ),
                      ),
                      if (loadingDetails) ...[
                        const SizedBox(height: 18),
                        const Center(
                          child: Text(
                            'Preparando el resumen…',
                            key: Key('loading_details_text'),
                            style: TextStyle(
                              color: AppColors.gray600,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ] else if (askActivities.isNotEmpty || askTasks.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        SectionCard(
                          key: const Key('missing_details_section'),
                          title: 'Datos por completar',
                          subtitle:
                              'Estas actividades y tareas no están en el evento de origen. Completa sus datos para confirmar.',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final index in askActivities)
                                ActivityDetailsInput(
                                  key: ValueKey('activity_details_$index'),
                                  index: index,
                                  name: event.schedule[index].name,
                                  initialDay: event.schedule[index].dayRelative,
                                  onChanged: (day, time) =>
                                      onActivityChanged(index, day, time),
                                ),
                              for (final index in askTasks)
                                TaskDetailsInput(
                                  key: ValueKey('task_details_$index'),
                                  index: index,
                                  name: event.tasks[index].name,
                                  onChanged: (days) =>
                                      onTaskChanged(index, days),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SectionCard(
                        title: 'Fechas de apertura y recordatorios',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final date in _openings)
                              SuggestedDateCard(
                                title: 'Apertura de inscripciones',
                                date: date,
                                eventDate: event.date,
                              ),
                            // Un recordatorio rechazado ya no está en la
                            // programación (F-05 CA-4), así que no se muestra.
                            for (final (index, date) in _reminders.indexed)
                              SuggestedDateCard(
                                title: 'Recordatorio ${index + 1}',
                                date: date,
                                eventDate: event.date,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (saveError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Text(
                    saveError!,
                    key: const Key('confirm_error_text'),
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              _ConfirmationBottomNav(
                isSaving: isSaving,
                canConfirm: !loadingDetails && !hasMissingDetails,
                onConfirm: onConfirm,
                onCancel: onCancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.gray500,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmationBottomNav extends StatelessWidget {
  final bool isSaving;
  final bool canConfirm;
  final void Function() onConfirm;
  final void Function() onCancel;

  const _ConfirmationBottomNav({
    required this.isSaving,
    required this.canConfirm,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.gray200)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 8,
          children: [
            SecondaryButton(
              buttonKey: const Key('cancel_confirmation_button'),
              onPressed: isSaving ? null : onCancel,
              label: 'Salir sin guardar',
            ),
            PrimaryButton(
              buttonKey: const Key('confirm_event_button'),
              onPressed: isSaving || !canConfirm ? null : onConfirm,
              isLoading: isSaving,
              icon: Icons.check_circle_outline_rounded,
              label: 'Confirmar evento',
            ),
          ],
        ),
      ),
    );
  }
}
