import 'package:flutter/material.dart';

import 'package:app/components/confirm_dialog.dart';
import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/pages/confirm_event_page.dart';
import 'package:app/services/events_service.dart';

/// Screen anfitriona de la confirmación final del evento (F-06).
/// Completa los datos de actividades y tareas, guarda el evento en Supabase
/// y lo entrega a EventsScreen con onEventCreated; EventsScreen lo agrega a
/// su lista y abre el detalle. Si la persona sale sin confirmar, borra el
/// evento que quedó en configuración.
class ConfirmEventScreen extends StatefulWidget {
  final AuthUser user;
  final Event draft;
  final Event? baseEvent;

  /// Servicio que completa y guarda el evento. Si no llega, se usa el real.
  final EventsService? service;
  final ValueChanged<Event>? onEventCreated;

  const ConfirmEventScreen({
    super.key,
    required this.user,
    required this.draft,
    this.baseEvent,
    this.service,
    this.onEventCreated,
  });

  @override
  State<ConfirmEventScreen> createState() => _ConfirmEventScreenState();
}

class _ConfirmEventScreenState extends State<ConfirmEventScreen> {
  late final EventsService _service = widget.service ?? EventsService();

  /// El evento que se va a guardar: empieza como llega del paso 3 y se
  /// completa con los datos del evento de origen y lo que escribe la persona.
  late var _event = widget.draft;
  var _loadingDetails = true;
  // Actividades y tareas que se piden en el resumen. No cambian mientras la
  // persona escribe, así los campos no desaparecen a mitad de un número.
  var _askActivities = <int>{};
  var _askTasks = <int>{};
  // De las anteriores, las que todavía no tienen datos válidos.
  var _missingActivities = <int>{};
  var _missingTasks = <int>{};
  var _isSaving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    ConfirmationDetails details;
    try {
      details = await _service.completeDetails(widget.user, widget.draft);
    } catch (_) {
      // Si no se pudieron buscar los datos, se piden todos a mano.
      details = ConfirmationDetails.allMissing(widget.draft);
    }
    if (!mounted) return;
    setState(() {
      _event = details.event;
      _askActivities = details.missingActivities;
      _askTasks = details.missingTasks;
      _missingActivities = details.missingActivities;
      _missingTasks = details.missingTasks;
      _loadingDetails = false;
    });
  }

  /// La persona escribió el día o la hora de una actividad que faltaba.
  void _changeActivity(int index, int day, String? time) {
    final current = _event.schedule[index];
    final changed = ScheduleActivity(
      name: current.name,
      dayRelative: day,
      time: time ?? current.time,
    );
    setState(() {
      _event = _event.copyWith(
        schedule: [
          for (final (i, activity) in _event.schedule.indexed)
            i == index ? changed : activity,
        ],
      );
      _missingActivities = changed.hasTime
          ? ({..._missingActivities}..remove(index))
          : {..._missingActivities, index};
      _saveError = null;
    });
  }

  /// La persona escribió el plazo de una tarea que faltaba. Nulo mientras el
  /// texto no sea un número válido.
  void _changeTask(int index, int? days) {
    final current = _event.tasks[index];
    setState(() {
      if (days != null) {
        _event = _event.copyWith(
          tasks: [
            for (final (i, task) in _event.tasks.indexed)
              i == index
                  ? EventTask(
                      name: current.name,
                      responsible: current.responsible,
                      responsibleId: current.responsibleId,
                      daysBeforeDue: days,
                    )
                  : task,
          ],
        );
        _missingTasks = {..._missingTasks}..remove(index);
      } else {
        _missingTasks = {..._missingTasks, index};
      }
      _saveError = null;
    });
  }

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

    // El evento en configuración se descarta para que no quede en la base
    // (F-06 A2). Si el borrado falla, igual se sale: un evento en
    // `configuring` no aparece en la lista ni sirve de evento similar.
    try {
      await _service.discardEvent(widget.user, widget.draft.id);
    } catch (_) {
      // Se sale de todas formas; ver el comentario de arriba.
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _confirmEvent() async {
    if (_isSaving || _loadingDetails) return;
    if (_missingActivities.isNotEmpty || _missingTasks.isNotEmpty) {
      setState(() => _saveError = 'Completa los datos que faltan');
      return;
    }
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final saved = await _service.confirmEvent(widget.user, _event);
      if (!mounted) return;

      // El aviso se muestra antes de entregar el evento, porque al recibirlo
      // EventsScreen cierra esta pantalla.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Evento configurado'),
          duration: Duration(seconds: 3),
        ),
      );
      setState(() => _isSaving = false);
      widget.onEventCreated?.call(saved);
    } on EventsServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = e.error == EventsError.noAccess
            ? 'Solo un administrador puede configurar eventos.'
            : 'No se pudo guardar el evento';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'No se pudo guardar el evento';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // La flecha atrás regresa al paso 3 para corregir algo (F-06 A1); solo
    // "Salir sin guardar" descarta el evento.
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Confirmar evento')),
        body: ConfirmEventPage(
          event: _event,
          isSaving: _isSaving,
          loadingDetails: _loadingDetails,
          askActivities: _askActivities,
          askTasks: _askTasks,
          hasMissingDetails:
              _missingActivities.isNotEmpty || _missingTasks.isNotEmpty,
          saveError: _saveError,
          onActivityChanged: _changeActivity,
          onTaskChanged: _changeTask,
          onConfirm: _confirmEvent,
          onCancel: _promptExitWithoutSaving,
        ),
      ),
    );
  }
}
