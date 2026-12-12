import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../models/event.dart';
import '../pages/new_event_page.dart';
import '../services/events_service.dart';
import '../services/recommendations_service.dart';
import '../services/suggested_dates_service.dart';
import 'recommendation_screen.dart';

/// Screen anfitriona del formulario de evento (F-03).
/// Soporta tanto la creación de un nuevo evento en el paso 1 del asistente
/// como la edición de un evento ya existente.
class NewEventScreen extends StatefulWidget {
  final AuthUser user;

  /// Eventos de la organización, que llegan desde EventsScreen (la dueña de
  /// la lista). Esta pantalla solo los lee: no los modifica.
  final List<Event> events;
  final Event? baseEvent;
  final Event? eventToEdit;
  final ValueChanged<Event>? onEventCreated;
  final ValueChanged<Event>? onEventUpdated;

  /// Servicios que guardan el evento y buscan las sugerencias. Si no llegan,
  /// se usan los reales; los tests entregan unos en memoria.
  final EventsService? service;
  final RecommendationsService? recommendationsService;

  /// Servicio de fechas del paso 3 (F-05). Si no llega, se usa el real.
  final SuggestedDatesService? suggestedDatesService;

  const NewEventScreen({
    super.key,
    required this.user,
    required this.events,
    this.baseEvent,
    this.eventToEdit,
    this.onEventCreated,
    this.onEventUpdated,
    this.service,
    this.recommendationsService,
    this.suggestedDatesService,
  });

  @override
  State<NewEventScreen> createState() => _NewEventScreenState();
}

class _NewEventScreenState extends State<NewEventScreen> {
  // Solo se crea al guardar un evento nuevo; al editar nunca se usa.
  late final EventsService _service = widget.service ?? EventsService();
  late Event? _baseEvent;
  String _name = '';
  String _attendees = '';
  EventCategory? _category;
  EventModality? _modality;
  DateTime? _date;

  // Se vuelve verdadero la primera vez que se pulsa Siguiente o Guardar con
  // campos sin llenar. Desde ahí cada campo muestra su error, y el error se
  // quita solo en cuanto el campo se llena.
  bool _showErrors = false;

  // Estado del guardado en Supabase (F-03). `_createdEvent` es el evento que
  // ya se guardó: si la persona vuelve del paso 2 y cambia un dato, se
  // actualiza esa misma fila en vez de crear otra.
  bool _isSaving = false;
  String? _saveError;
  Event? _createdEvent;

  // Verdadero desde que se cambia el tipo o la modalidad de un evento ya
  // guardado hasta que el paso 2 logra armar las sugerencias nuevas. Si ese
  // paso falla y la persona vuelve, la bandera sigue puesta.
  bool _regeneratePending = false;

  List<Event> get _availableEvents {
    return widget.events
        .where((event) => event.organizationId == widget.user.organizationId)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    if (widget.eventToEdit != null) {
      final ev = widget.eventToEdit!;
      _name = ev.name;
      _attendees = ev.estimatedAttendees.toString();
      _category = ev.category;
      _modality = ev.modality;
      _date = ev.date;
      _baseEvent = null;
    } else {
      _applyBaseEvent(widget.baseEvent);
    }
  }

  void _applyBaseEvent(Event? event) {
    _baseEvent = event;
    if (event != null) {
      _category = event.category;
      _modality = event.modality;
      _attendees = event.estimatedAttendees.toString();
    }
  }

  void _onBaseEventChanged(String? eventId) {
    Event? selected;
    for (final event in _availableEvents) {
      if (event.id == eventId) {
        selected = event;
        break;
      }
    }

    setState(() {
      if (selected == null) {
        _baseEvent = null;
        return;
      }
      _applyBaseEvent(selected);
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Al editar un evento que ya pasó, el primer día del selector es su
    // fecha: si fuera hoy, el selector fallaría con una fecha inicial previa.
    final first = _date != null && _date!.isBefore(today) ? _date! : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 30)),
      firstDate: first,
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Selecciona la fecha del evento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (!mounted) return;
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  // Errores de cada campo. Devuelven null si el campo está bien o si todavía
  // no se ha intentado continuar.
  String? get _nameError {
    if (!_showErrors || _name.trim().isNotEmpty) return null;
    return 'Escribe el nombre del evento';
  }

  String? get _categoryError {
    if (!_showErrors || _category != null) return null;
    return 'Selecciona el tipo de evento';
  }

  String? get _modalityError {
    if (!_showErrors || _modality != null) return null;
    return 'Selecciona la modalidad';
  }

  String? get _attendeesError {
    if (!_showErrors) return null;
    final attendees = int.tryParse(_attendees.trim());
    if (attendees != null && attendees > 0) return null;
    return 'Escribe un número de asistentes mayor que cero';
  }

  String? get _dateError {
    if (!_showErrors) return null;
    if (_date == null) return 'Selecciona la fecha del evento';
    // Al crear, la fecha debe ser hoy o después. Al editar no se exige,
    // para poder corregir otros datos de un evento que ya pasó.
    final today = DateUtils.dateOnly(DateTime.now());
    if (widget.eventToEdit == null && _date!.isBefore(today)) {
      return 'La fecha no puede ser anterior a hoy';
    }
    return null;
  }

  bool get _hasErrors =>
      _nameError != null ||
      _categoryError != null ||
      _modalityError != null ||
      _attendeesError != null ||
      _dateError != null;

  Future<void> _save() async {
    // Valida antes de continuar: si falta algún campo obligatorio, se
    // muestran los errores y no se avanza.
    setState(() => _showErrors = true);
    if (_hasErrors) return;

    if (widget.eventToEdit != null) {
      final updated = widget.eventToEdit!.copyWith(
        name: _name.trim(),
        category: _category,
        modality: _modality,
        estimatedAttendees: int.tryParse(_attendees) ?? widget.eventToEdit!.estimatedAttendees,
        date: _date,
      );
      widget.onEventUpdated?.call(updated);
      Navigator.of(context).pop(updated);
      return;
    }

    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    final draft = EventDraft(
      name: _name.trim(),
      category: _category!,
      modality: _modality!,
      estimatedAttendees: int.parse(_attendees.trim()),
      date: _date!,
      baseEventId: _baseEvent?.id,
    );

    try {
      final created = _createdEvent;
      // Si cambió el tipo o la modalidad, las sugerencias guardadas ya no
      // corresponden al evento y el paso 2 las arma de nuevo.
      if (created != null &&
          (created.category != draft.category ||
              created.modality != draft.modality)) {
        _regeneratePending = true;
      }
      final saved = created == null
          ? await _service.createEvent(widget.user, draft)
          : await _service.updateEvent(
              widget.user,
              created.copyWith(
                name: draft.name,
                category: draft.category,
                modality: draft.modality,
                estimatedAttendees: draft.estimatedAttendees,
                date: draft.date,
                baseEventId: draft.baseEventId,
                baseEventName: _baseEvent?.name,
                clearBase: _baseEvent == null,
              ),
            );
      if (!mounted) return;
      setState(() {
        _createdEvent = saved;
        _isSaving = false;
      });
      _goToRecommendations(saved, regenerate: _regeneratePending);
    } on EventsServiceException catch (e) {
      if (!mounted) return;
      // Los datos escritos se conservan para poder reintentar.
      setState(() {
        _isSaving = false;
        _saveError = switch (e.error) {
          EventsError.noAccess =>
            'Solo un administrador puede configurar eventos.',
          EventsError.notFound =>
            'No se encontró el tipo de evento o el evento ya no existe',
          EventsError.network => 'No se pudo guardar. Revisa tu conexión',
          EventsError.unknown =>
            'No se pudo guardar el evento. Revisa los datos e inténtalo de nuevo',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'No se pudo guardar. Revisa tu conexión';
      });
    }
  }

  void _goToRecommendations(Event saved, {required bool regenerate}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecommendationScreen(
          user: widget.user,
          draft: saved,
          baseEvent: _baseEvent,
          history: widget.events,
          service: widget.recommendationsService,
          // Los servicios del paso 3 y de la confirmación (F-05, F-06).
          datesService: widget.suggestedDatesService,
          eventsService: widget.service,
          regenerate: regenerate,
          onGenerated: () => _regeneratePending = false,
          onEventCreated: widget.onEventCreated,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.eventToEdit != null;

    if (!widget.user.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: Text(isEditing ? 'Editar evento' : 'Nuevo evento')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Solo un administrador puede configurar eventos.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF000000),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEditing ? 'Editar evento' : 'Nuevo evento'),
            Text(
              isEditing
                  ? 'Modificar características'
                  : 'Paso 1 de 3 · Características',
              style: const TextStyle(
                color: Color(0xFF737373),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: NewEventPage(
        isEditing: isEditing,
        name: _name,
        attendees: _attendees,
        category: _category,
        modality: _modality,
        date: _date,
        nameError: _nameError,
        categoryError: _categoryError,
        modalityError: _modalityError,
        attendeesError: _attendeesError,
        dateError: _dateError,
        baseEvent: _baseEvent,
        availableEvents: _availableEvents,
        isSaving: _isSaving,
        saveError: _saveError,
        onNameChanged: (value) => setState(() => _name = value),
        onAttendeesChanged: (value) => setState(() => _attendees = value),
        onCategoryChanged: (value) => setState(() => _category = value),
        onModalityChanged: (value) => setState(() => _modality = value),
        onDateTap: _pickDate,
        onBaseEventChanged: _onBaseEventChanged,
        onClearBase: () => setState(() => _baseEvent = null),
        onCancel: () => Navigator.of(context).pop(),
        onSave: _save,
      ),
    );
  }
}
