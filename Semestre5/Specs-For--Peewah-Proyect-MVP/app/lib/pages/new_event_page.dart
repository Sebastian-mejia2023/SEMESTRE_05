import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/date_formatters.dart';
import '../models/event.dart';
import '../components/section_card.dart';
import '../components/step_indicator.dart';
import '../components/primary_button.dart';
import '../components/secondary_button.dart';
import '../components/app_text_field.dart';

class NewEventPage extends StatelessWidget {
  final bool isEditing;
  final String name;
  final String attendees;
  final EventCategory? category;
  final EventModality? modality;
  final DateTime? date;

  /// Errores de validación que calcula la Screen. Si un campo tiene error,
  /// se muestra debajo de él en rojo; si es null, no se muestra nada.
  final String? nameError;
  final String? categoryError;
  final String? modalityError;
  final String? attendeesError;
  final String? dateError;
  final Event? baseEvent;
  final List<Event> availableEvents;

  /// Verdadero mientras la Screen guarda el evento (F-03). Bloquea el botón.
  final bool isSaving;

  /// Mensaje de error al guardar; los datos del formulario se conservan.
  final String? saveError;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String> onAttendeesChanged;
  final ValueChanged<EventCategory?> onCategoryChanged;
  final ValueChanged<EventModality?> onModalityChanged;
  final VoidCallback onDateTap;
  final ValueChanged<String?> onBaseEventChanged;
  final VoidCallback onClearBase;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const NewEventPage({
    super.key,
    this.isEditing = false,
    required this.name,
    required this.attendees,
    required this.category,
    required this.modality,
    required this.date,
    this.nameError,
    this.categoryError,
    this.modalityError,
    this.attendeesError,
    this.dateError,
    required this.baseEvent,
    required this.availableEvents,
    this.isSaving = false,
    this.saveError,
    required this.onNameChanged,
    required this.onAttendeesChanged,
    required this.onCategoryChanged,
    required this.onModalityChanged,
    required this.onDateTap,
    required this.onBaseEventChanged,
    required this.onClearBase,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isEditing) ...[
                  const StepIndicator(
                    currentStep: 1,
                    labels: [
                      'Características',
                      'Bloques sugeridos',
                      'Fechas sugeridas',
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
                Text(
                  isEditing ? 'Editar evento' : 'Describe el nuevo evento',
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isEditing
                      ? 'Modifica las características del evento y guarda los cambios.'
                      : 'Estos datos permiten buscar eventos similares y preparar la configuración sugerida.',
                  style: const TextStyle(
                    color: AppColors.gray600,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                if (!isEditing) ...[
                  _BaseEventSection(
                    baseEvent: baseEvent,
                    availableEvents: availableEvents,
                    onChanged: onBaseEventChanged,
                    onClear: onClearBase,
                  ),
                  const SizedBox(height: 16),
                ],
                SectionCard(
                  icon: Icons.event_note_outlined,
                  title: 'Características del evento',
                  subtitle: 'Todos los campos son obligatorios.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppTextField(
                        fieldKey: const Key('event_name_input'),
                        initialValue: name,
                        onChanged: onNameChanged,
                        textInputAction: TextInputAction.next,
                        labelText: 'Nombre del evento *',
                        hintText: 'Ej. Congreso de Innovación 2026',
                        prefixIcon: Icons.title_outlined,
                        errorText: nameError,
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 560;
                          final categoryField =
                              DropdownButtonFormField<EventCategory>(
                                key: ValueKey(
                                  'category-${category?.name ?? 'none'}',
                                ),
                                initialValue: category,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Tipo de evento *',
                                  prefixIcon: const Icon(
                                    Icons.category_outlined,
                                  ),
                                  errorText: categoryError,
                                ),
                                hint: const Text('Selecciona un tipo'),
                                items: [
                                  for (final item in EventCategory.values)
                                    DropdownMenuItem(
                                      value: item,
                                      child: Text(item.label),
                                    ),
                                ],
                                onChanged: onCategoryChanged,
                              );
                          final modalityField =
                              DropdownButtonFormField<EventModality>(
                                key: ValueKey(
                                  'modality-${modality?.name ?? 'none'}',
                                ),
                                initialValue: modality,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Modalidad *',
                                  prefixIcon: const Icon(Icons.public_outlined),
                                  errorText: modalityError,
                                ),
                                hint: const Text('Selecciona una modalidad'),
                                items: [
                                  for (final item in EventModality.values)
                                    DropdownMenuItem(
                                      value: item,
                                      child: Text(item.label),
                                    ),
                                ],
                                onChanged: onModalityChanged,
                              );

                          if (!isWide) {
                            return Column(
                              children: [
                                categoryField,
                                const SizedBox(height: 14),
                                modalityField,
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(child: categoryField),
                              const SizedBox(width: 14),
                              Expanded(child: modalityField),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 560;
                          // La llave cambia con el evento base: el campo
                          // solo lee initialValue al crearse, así que sin
                          // ella no mostraría los asistentes del nuevo base.
                          final attendeesField = KeyedSubtree(
                            key: ValueKey('attendees-${baseEvent?.id}'),
                            child: AppTextField(
                              fieldKey: const Key('event_attendees_input'),
                              initialValue: attendees,
                              onChanged: onAttendeesChanged,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              labelText: 'Número de asistentes *',
                              hintText: 'Ej. 250',
                              prefixIcon: Icons.people_outline,
                              errorText: attendeesError,
                            ),
                          );
                          final dateField = _DateField(
                            date: date,
                            errorText: dateError,
                            onTap: onDateTap,
                          );

                          if (!isWide) {
                            return Column(
                              children: [
                                attendeesField,
                                const SizedBox(height: 14),
                                dateField,
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(child: attendeesField),
                              const SizedBox(width: 14),
                              Expanded(child: dateField),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'La fecha no puede ser anterior a hoy y el número de asistentes debe ser mayor que cero.',
                        style: TextStyle(
                          color: AppColors.gray500,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (saveError != null) ...[
                  Text(
                    saveError!,
                    key: const Key('save_event_error'),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SecondaryButton(
                      buttonKey: const Key('cancel_event_button'),
                      onPressed: onCancel,
                      label: 'Cancelar',
                    ),
                    PrimaryButton(
                      buttonKey: const Key('save_event_button'),
                      onPressed: isSaving ? null : onSave,
                      icon: isEditing
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      label: isSaving
                          ? 'Guardando…'
                          : (isEditing ? 'Guardar cambios' : 'Siguiente'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (!isEditing)
                  const Text(
                    'En el siguiente paso verás los bloques sugeridos a partir de eventos similares.',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: AppColors.gray500,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BaseEventSection extends StatelessWidget {
  final Event? baseEvent;
  final List<Event> availableEvents;
  final ValueChanged<String?> onChanged;
  final VoidCallback onClear;

  const _BaseEventSection({
    required this.baseEvent,
    required this.availableEvents,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      icon: Icons.content_copy_outlined,
      title: 'Evento de referencia (opcional)',
      subtitle:
          'Puedes elegir un evento anterior para precargar su configuración.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey('base-${baseEvent?.id ?? 'none'}'),
            initialValue: baseEvent?.id ?? '',
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Usar un evento como base',
              prefixIcon: Icon(Icons.link_rounded),
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Sin evento base')),
              for (final event in availableEvents)
                DropdownMenuItem(
                  value: event.id,
                  child: Text(
                    event.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: onChanged,
          ),
          if (baseEvent != null) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('base_event_banner'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.black,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.bookmark_added_outlined,
                    color: AppColors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Usando como base: ${baseEvent!.name}',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Se precargaron el tipo, la modalidad y el tamaño estimado.',
                          style: TextStyle(
                            color: AppColors.gray300,
                            fontSize: 11.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onClear,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Quitar'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final DateTime? date;
  final String? errorText;
  final VoidCallback onTap;

  const _DateField({
    required this.date,
    required this.onTap,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('event_date_field'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        isEmpty: date == null,
        decoration: InputDecoration(
          labelText: 'Fecha del evento *',
          prefixIcon: const Icon(Icons.calendar_today_outlined),
          errorText: errorText,
        ),
        child: Text(
          date == null ? 'Selecciona una fecha' : formatLongDate(date!),
          style: TextStyle(
            color: date == null ? AppColors.gray400 : AppColors.black,
            fontSize: 14,
            fontWeight: date == null ? FontWeight.w400 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
