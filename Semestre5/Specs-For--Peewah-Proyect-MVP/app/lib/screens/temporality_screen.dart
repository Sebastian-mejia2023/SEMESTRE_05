import 'package:flutter/material.dart';

import 'package:app/components/app_text_field.dart';
import 'package:app/components/confirm_dialog.dart';
import 'package:app/components/primary_button.dart';
import 'package:app/components/secondary_button.dart';
import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/pages/temporality_page.dart';
import 'package:app/screens/confirm_event_screen.dart';
import 'package:app/services/events_service.dart';
import 'package:app/services/suggested_dates_service.dart';

/// Screen anfitriona del paso 3 del flujo guiado (F-05).
/// Carga las fechas sugeridas desde Supabase, guarda la decisión de cada una,
/// valida aperturas y recordatorios, y abre el resumen (F-06).
class TemporalityScreen extends StatefulWidget {
  final AuthUser user;

  /// Evento con los bloques ya decididos en el paso 2.
  final Event draft;
  final Event? baseEvent;

  /// Servicio que arma y guarda las fechas. Si no llega, se usa el real.
  final SuggestedDatesService? service;

  /// Servicio de eventos que se pasa a la confirmación (F-06).
  final EventsService? eventsService;
  final ValueChanged<Event>? onEventCreated;

  const TemporalityScreen({
    super.key,
    required this.user,
    required this.draft,
    this.baseEvent,
    this.service,
    this.eventsService,
    this.onEventCreated,
  });

  @override
  State<TemporalityScreen> createState() => _TemporalityScreenState();
}

class _TemporalityScreenState extends State<TemporalityScreen> {
  late final SuggestedDatesService _service =
      widget.service ?? SuggestedDatesService();
  late final EventsService _eventsService =
      widget.eventsService ?? EventsService();
  var _loading = true;
  var _usesTypicalCurve = false;
  var _openingAdjustedToToday = false;
  var _noSuggestions = false;
  // Decisiones que todavía se están guardando; mientras haya alguna no se
  // decide otra fecha ni se avanza.
  var _pendingSaves = 0;
  SuggestedDate? _openingDate;
  var _reminders = <SuggestedDate>[];
  String? _loadError;
  String? _saveError;
  String? _openingError;
  String? _reminderError;

  @override
  void initState() {
    super.initState();
    _loadDates();
  }

  /// Días que faltan desde hoy hasta el evento.
  int get _daysToEvent {
    final today = DateUtils.dateOnly(DateTime.now());
    return DateUtils.dateOnly(widget.draft.date).difference(today).inDays;
  }

  Future<void> _loadDates() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final suggestions = await _service.suggest(widget.draft, widget.user);
      if (!mounted) return;

      SuggestedDate? opening;
      final reminders = <SuggestedDate>[];
      for (final date in suggestions.dates) {
        if (date.type == SuggestedDateType.apertura) {
          opening = date;
        } else {
          reminders.add(date);
        }
      }

      setState(() {
        _openingDate = opening;
        _reminders = reminders;
        _usesTypicalCurve = suggestions.usesTypicalCurve;
        _openingAdjustedToToday = suggestions.openingAdjustedToToday;
        _noSuggestions = suggestions.noSuggestions;
        _loading = false;
      });
    } on SuggestedDatesServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = switch (e.error) {
          SuggestedDatesError.noAccess =>
            'Solo un administrador puede configurar eventos.',
          SuggestedDatesError.notFound =>
            'No se encontró el evento. Vuelve al paso 1',
          _ => 'No se pudieron calcular las fechas',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'No se pudieron calcular las fechas';
      });
    }
  }

  /// Reemplaza una fecha (la apertura o un recordatorio) en pantalla.
  void _replace(SuggestedDate from, SuggestedDate to) {
    if (identical(from, _openingDate)) {
      _openingDate = to;
      return;
    }
    _reminders = [
      for (final reminder in _reminders) identical(reminder, from) ? to : reminder,
    ];
  }

  /// Aplica la decisión en pantalla y la guarda en Supabase. Si no se puede
  /// guardar, solo esa fecha vuelve a como estaba y se avisa.
  Future<void> _updateDate(SuggestedDate before, SuggestedDate changed) async {
    if (_pendingSaves > 0) return;
    setState(() {
      _replace(before, changed);
      _saveError = null;
      _pendingSaves++;
    });
    try {
      await _service.saveDecision(changed, widget.user);
      if (!mounted) return;
      setState(() => _pendingSaves--);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pendingSaves--;
        _replace(changed, before);
        _saveError = 'No se pudo guardar la decisión. Inténtalo de nuevo';
      });
    }
  }

  /// Revisa los días de una apertura escrita a mano. Devuelve el error o
  /// nulo si sirve.
  String? _openingProblem(int days) {
    // Si el evento es hoy, la única apertura posible es abrir hoy mismo.
    if (_daysToEvent <= 0 && days == 0) return null;
    if (days <= 0) return 'La apertura debe ser antes del evento';
    if (days > _daysToEvent) return 'La apertura no puede ser antes de hoy';
    return null;
  }

  /// Convierte lo que se escribió en el diálogo en días. Devuelve nulo si no
  /// es un número.
  int? _parseDays(String text) => int.tryParse(text.trim());

  static const _notANumber = 'Escribe un número de días';

  /// Revisa los días de un recordatorio: debe caer entre la apertura y el
  /// evento.
  String? _reminderProblem(int days) {
    if (days <= 0) return 'El recordatorio debe ser antes del evento';
    final openingDays = _openingDate?.currentDaysBefore;
    if (openingDays != null && days >= openingDays) {
      return 'El recordatorio debe ser después de la apertura';
    }
    return null;
  }

  void _acceptOpening() {
    final opening = _openingDate;
    if (opening == null || _pendingSaves > 0) return;
    final problem = _openingProblem(opening.daysBeforeSuggested);
    if (problem != null) {
      setState(() => _openingError = problem);
      return;
    }
    setState(() => _openingError = null);
    _updateDate(opening, opening.accept());
  }

  Future<void> _editOpening() async {
    final opening = _openingDate;
    if (opening == null || _pendingSaves > 0) return;
    final text = await _showEditDaysDialog(
      title: 'Editar apertura de inscripciones',
      initialDays: opening.daysBeforeFinal ?? opening.daysBeforeSuggested,
    );
    if (text == null || !mounted) return;
    final newDays = _parseDays(text);
    if (newDays == null) {
      setState(() => _openingError = _notANumber);
      return;
    }

    final problem = _openingProblem(newDays);
    if (problem != null) {
      setState(() => _openingError = problem);
      return;
    }
    setState(() => _openingError = null);
    await _updateDate(opening, opening.edit(newDays));
  }

  /// Rechazar la apertura pide escribir a mano cuántos días antes abrir. Si
  /// la persona escribe un número válido, se guarda como editada; si no, se
  /// guarda como rechazada y no se puede avanzar (CA-7).
  Future<void> _rejectOpening() async {
    final opening = _openingDate;
    if (opening == null || _pendingSaves > 0) return;
    final text = await _showEditDaysDialog(
      title: 'Definir apertura de inscripciones',
      initialDays: opening.daysBeforeSuggested > 0
          ? opening.daysBeforeSuggested
          : 15,
      instruction:
          'Escribe a mano cuántos días antes del evento abrir las inscripciones:',
    );
    if (!mounted) return;

    // Cancelar deja la apertura rechazada; un texto que no es número o un
    // valor que no cumple también, con su aviso.
    final newDays = text == null ? null : _parseDays(text);
    final problem = text == null
        ? null
        : newDays == null
        ? _notANumber
        : _openingProblem(newDays);
    if (newDays != null && problem == null) {
      setState(() => _openingError = null);
      await _updateDate(opening, opening.edit(newDays));
      return;
    }
    setState(() => _openingError = problem);
    await _updateDate(opening, opening.reject());
  }

  void _acceptReminder(int index) {
    if (_pendingSaves > 0) return;
    final reminder = _reminders[index];
    final problem = _reminderProblem(reminder.daysBeforeSuggested);
    if (problem != null) {
      setState(() => _reminderError = problem);
      return;
    }
    setState(() => _reminderError = null);
    _updateDate(reminder, reminder.accept());
  }

  Future<void> _editReminder(int index) async {
    if (_pendingSaves > 0) return;
    final reminder = _reminders[index];
    final text = await _showEditDaysDialog(
      title: 'Editar recordatorio ${index + 1}',
      initialDays: reminder.daysBeforeFinal ?? reminder.daysBeforeSuggested,
    );
    if (text == null || !mounted) return;
    final newDays = _parseDays(text);
    if (newDays == null) {
      setState(() => _reminderError = _notANumber);
      return;
    }

    // Un valor que no cumple no se guarda (CA-3).
    final problem = _reminderProblem(newDays);
    if (problem != null) {
      setState(() => _reminderError = problem);
      return;
    }
    setState(() => _reminderError = null);
    await _updateDate(reminder, reminder.edit(newDays));
  }

  void _rejectReminder(int index) {
    if (_pendingSaves > 0) return;
    final reminder = _reminders[index];
    setState(() => _reminderError = null);
    _updateDate(reminder, reminder.reject());
  }

  /// Pide los días antes del evento. Devuelve el texto escrito, o nulo si
  /// la persona canceló.
  Future<String?> _showEditDaysDialog({
    required String title,
    required int initialDays,
    String? instruction,
  }) async {
    final controller = TextEditingController(text: initialDays.toString());
    // El controlador no se libera aquí: el diálogo todavía lo usa mientras
    // se cierra con su animación.
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (instruction != null) ...[
              Text(instruction, style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 12),
            ],
            AppTextField(
              fieldKey: const Key('edit_days_input'),
              controller: controller,
              keyboardType: TextInputType.number,
              labelText: 'Días antes del evento',
              hintText: 'Ej. 30',
            ),
          ],
        ),
        actions: [
          SecondaryButton(
            label: 'Cancelar',
            onPressed: () => Navigator.of(context).pop(),
          ),
          PrimaryButton(
            buttonKey: const Key('save_days_dialog_button'),
            label: 'Guardar',
            onPressed: () => Navigator.of(context).pop(controller.text),
          ),
        ],
      ),
    );
  }

  /// Salir del asistente desde el paso 3 (F-06 A2, CA-4): pregunta y, si la
  /// persona confirma, borra el evento que quedó en configuración.
  Future<void> _promptExitWithoutSaving() async {
    final exit = await ConfirmDialog.show(
      context: context,
      title: '¿Salir sin guardar?',
      message: 'Se perderá lo que no confirmaste',
      confirmLabel: 'Salir sin guardar',
      cancelLabel: 'Continuar editando',
      isDestructive: true,
      confirmKey: const Key('confirm_exit_without_saving'),
      cancelKey: const Key('continue_editing_button'),
    );
    if (exit != true || !mounted) return;
    // Si el borrado falla, igual se sale: un evento en `configuring` no
    // aparece en la lista ni sirve de evento similar.
    try {
      await _eventsService.discardEvent(widget.user, widget.draft.id);
    } catch (_) {
      // Se sale de todas formas.
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _next() {
    if (_pendingSaves > 0) {
      setState(() => _saveError = 'Espera a que se guarde la decisión');
      return;
    }
    final opening = _openingDate;
    if (opening == null) return;

    // No se avanza sin una apertura válida (CA-7).
    final openingDays = opening.currentDaysBefore;
    if (openingDays == null || _openingProblem(openingDays) != null) {
      setState(() => _openingError = 'Escribe cuándo abrir las inscripciones');
      return;
    }

    // Como en el paso 2, no se avanza mientras quede una fecha sin decidir
    // (F-06: solo se confirma con los tres pasos completos).
    final undecided = [opening, ..._reminders].any(
      (date) => date.decision == RecommendationDecision.pendiente,
    );
    if (undecided) {
      setState(
        () => _saveError =
            'Decide qué haces con la apertura y cada recordatorio',
      );
      return;
    }

    for (final reminder in _reminders) {
      final days = reminder.currentDaysBefore;
      if (days == null) continue;
      final problem = _reminderProblem(days);
      if (problem != null) {
        setState(() => _reminderError = problem);
        return;
      }
    }

    final eventWithDates = widget.draft.copyWith(
      recommendation: widget.draft.recommendation.copyWith(
        dates: [opening, ..._reminders],
      ),
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConfirmEventScreen(
          user: widget.user,
          draft: eventWithDates,
          baseEvent: widget.baseEvent,
          service: widget.eventsService,
          onEventCreated: widget.onEventCreated,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nuevo evento'),
            Text(
              'Paso 3 de 3 · Fechas sugeridas',
              style: TextStyle(
                color: Color(0xFF737373),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('temporality_exit_button'),
            onPressed: _pendingSaves > 0 ? null : _promptExitWithoutSaving,
            child: const Text('Salir sin guardar'),
          ),
        ],
      ),
      body: TemporalityPage(
        eventName: widget.draft.name,
        categoryLabel: widget.draft.category.label,
        eventDate: widget.draft.date,
        loading: _loading,
        errorMessage: _loadError,
        saveError: _saveError,
        noSuggestions: _noSuggestions,
        usesTypicalCurve: _usesTypicalCurve,
        openingAdjustedToToday: _openingAdjustedToToday,
        openingDate: _openingDate,
        reminders: _reminders,
        openingError: _openingError,
        reminderError: _reminderError,
        onRetry: _loadDates,
        onAcceptOpening: _acceptOpening,
        onEditOpening: _editOpening,
        onRejectOpening: _rejectOpening,
        onAcceptReminder: _acceptReminder,
        onEditReminder: _editReminder,
        onRejectReminder: _rejectReminder,
        onBack: () => Navigator.of(context).pop(),
        onNext: _next,
      ),
    );
  }
}
