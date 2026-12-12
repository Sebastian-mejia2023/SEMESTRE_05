import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../models/event.dart';
import '../pages/recommendation_page.dart';
import '../services/events_service.dart';
import '../services/recommendations_service.dart';
import '../services/suggested_dates_service.dart';
import 'edit_block_screen.dart';
import 'temporality_screen.dart';

/// Screen anfitriona del paso 2 del asistente (F-04).
/// Guarda los bloques sugeridos y la decisión de cada uno; la página solo
/// dibuja y reporta.
class RecommendationScreen extends StatefulWidget {
  final AuthUser user;

  /// Evento armado en el paso 1, todavía sin bloques decididos.
  final Event draft;
  final Event? baseEvent;

  /// Eventos anteriores de la organización. Ya no se usan: las sugerencias
  /// y las fechas del paso 3 (F-05) salen de Supabase. Se deja para no
  /// cambiar quién abre esta pantalla.
  final List<Event> history;

  /// Servicio que busca y guarda las sugerencias. Si no llega, se usa el real.
  final RecommendationsService? service;

  /// Servicios que solo se pasan al paso 3 y a la confirmación (F-05, F-06).
  final SuggestedDatesService? datesService;
  final EventsService? eventsService;

  /// Verdadero cuando la persona cambió el tipo o la modalidad al volver al
  /// paso 1: las sugerencias guardadas ya no sirven y se arman de nuevo.
  final bool regenerate;
  final ValueChanged<Event>? onEventCreated;

  /// Se llama cuando las sugerencias quedaron armadas y guardadas; la
  /// pantalla anfitriona del paso 1 la usa para saber que ya no hace falta
  /// regenerar.
  final void Function()? onGenerated;

  const RecommendationScreen({
    super.key,
    required this.user,
    required this.draft,
    required this.history,
    this.baseEvent,
    this.service,
    this.datesService,
    this.eventsService,
    this.regenerate = false,
    this.onGenerated,
    this.onEventCreated,
  });

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  late final RecommendationsService _service =
      widget.service ?? RecommendationsService();
  var _loading = true;
  var _usesTypicalConfiguration = false;
  var _noSuggestions = false;
  // Solo la primera búsqueda arma las sugerencias de nuevo; un reintento
  // no debe borrar las decisiones ya tomadas.
  late var _regenerate = widget.regenerate;
  var _showMissingDecisions = false;
  // Decisiones que todavía se están guardando; mientras haya alguna no se
  // avanza al paso 3.
  var _pendingSaves = 0;
  var _blocks = <RecommendationBlock>[];
  String? _recommendationId;
  String? _loadError;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final suggestions = await _service.generate(
        widget.draft,
        widget.user,
        regenerate: _regenerate,
      );
      if (!mounted) return;
      widget.onGenerated?.call();
      setState(() {
        _regenerate = false;
        _recommendationId = suggestions.recommendation.id;
        _blocks = suggestions.recommendation.blocks;
        _usesTypicalConfiguration = suggestions.usesTypicalConfiguration;
        _noSuggestions = suggestions.noSuggestions;
        _loading = false;
      });
    } on RecommendationsServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = switch (e.error) {
          RecommendationsError.noAccess =>
            'Solo un administrador puede configurar eventos.',
          RecommendationsError.notFound =>
            'No se encontró el evento. Vuelve al paso 1',
          _ => 'No se pudieron generar las sugerencias',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'No se pudieron generar las sugerencias';
      });
    }
  }

  /// Aplica la decisión en pantalla y la guarda en Supabase. Si no se puede
  /// guardar, el bloque vuelve a como estaba y se avisa.
  Future<void> _updateBlock(
    RecommendationBlockType type,
    RecommendationBlock Function(RecommendationBlock block) change,
  ) async {
    // Una decisión a la vez: mientras se guarda una, los botones no hacen
    // nada, así dos guardados nunca se cruzan ni llegan en desorden.
    if (_pendingSaves > 0) return;
    final before = _blocks.firstWhere((block) => block.type == type);
    final changed = change(before);
    setState(() {
      _blocks = [
        for (final block in _blocks) block.type == type ? changed : block,
      ];
      _showMissingDecisions = false;
      _saveError = null;
      _pendingSaves++;
    });
    try {
      await _service.saveDecision(changed, widget.user);
      if (!mounted) return;
      setState(() {
        _pendingSaves--;
        _saveError = null;
      });
    } catch (_) {
      if (!mounted) return;
      // Solo se devuelve este bloque: las decisiones de los demás siguen.
      setState(() {
        _pendingSaves--;
        _blocks = [
          for (final block in _blocks) block.type == type ? before : block,
        ];
        _saveError = 'No se pudo guardar la decisión. Inténtalo de nuevo';
      });
    }
  }

  Future<void> _editBlock(RecommendationBlockType type) async {
    final block = _blocks.firstWhere((block) => block.type == type);
    final items = await EditBlockScreen.open(context, block);
    if (!mounted || items == null) return;
    await _updateBlock(type, (block) => block.edit(items));
  }

  void _next() {
    if (_pendingSaves > 0) {
      setState(() => _saveError = 'Espera a que se guarde la decisión');
      return;
    }
    final allDecided = _blocks.every(
      (block) => block.decision != RecommendationDecision.pendiente,
    );
    if (!allDecided) {
      setState(() => _showMissingDecisions = true);
      return;
    }
    _goToNextStep(_eventWithDecisions());
  }

  /// Aplica las decisiones a la configuración operativa del evento:
  /// - un bloque rechazado deja su parte vacía;
  /// - un bloque editado reemplaza su parte con lo que escribió el
  ///   administrador (antes se quedaba con el contenido anterior);
  /// - un bloque aceptado pasa su contenido sugerido a la configuración.
  Event _eventWithDecisions() {
    final draft = widget.draft;
    final form = _blockOf(RecommendationBlockType.formulario);
    final schedule = _blockOf(RecommendationBlockType.cronograma);
    final tasks = _blockOf(RecommendationBlockType.tareas);

    // El evento llega del paso 1 sin configuración: cada parte sale del
    // contenido del bloque (aceptado: lo sugerido; editado: lo escrito).
    return draft.copyWith(
      registrationFields: form == null
          ? null
          : [for (final item in form.currentItems) _fieldFromItem(item)],
      schedule: schedule == null
          ? null
          : [
              for (final (index, item) in schedule.currentItems.indexed)
                _activityFromItem(item, index),
            ],
      tasks: tasks == null
          ? null
          : [
              for (final (index, item) in tasks.currentItems.indexed)
                _taskFromItem(item, index),
            ],
      recommendation: draft.recommendation.copyWith(
        id: _recommendationId,
        blocks: _blocks,
      ),
    );
  }

  RecommendationBlock? _blockOf(RecommendationBlockType type) =>
      _blocks.where((block) => block.type == type).firstOrNull;

  /// Convierte una línea del bloque editado en un campo del formulario.
  /// "Teléfono (obligatorio)" queda como el campo obligatorio "Teléfono";
  /// sin la marca, el campo queda opcional.
  RegistrationField _fieldFromItem(String item) {
    final isRequired = item.toLowerCase().contains('(obligatorio)');
    final name = item
        .replaceAll(
          RegExp(r'\s*\((obligatorio|opcional)\)\s*$', caseSensitive: false),
          '',
        )
        .trim();
    return RegistrationField(
      name: name.isEmpty ? item : name,
      required: isRequired,
    );
  }

  /// Convierte una línea del bloque editado en una actividad. Conserva el
  /// día y la hora de la actividad que estaba en la misma posición; si es
  /// una actividad nueva, queda el día del evento y la hora por definir.
  ScheduleActivity _activityFromItem(String item, int index) {
    final previous = widget.draft.schedule;
    final old = index < previous.length ? previous[index] : null;
    return ScheduleActivity(
      name: item,
      dayRelative: old?.dayRelative ?? 0,
      time: old?.time ?? '--:--',
    );
  }

  /// Convierte una línea del bloque editado en una tarea. Conserva el
  /// responsable y el plazo de la tarea que estaba en la misma posición; si
  /// es una tarea nueva, queda sin responsable y para el día del evento.
  EventTask _taskFromItem(String item, int index) {
    final previous = widget.draft.tasks;
    final old = index < previous.length ? previous[index] : null;
    return EventTask(
      name: item,
      responsible: old?.responsible ?? 'Sin responsable',
      daysBeforeDue: old?.daysBeforeDue ?? 0,
    );
  }

  /// Conecta con el paso 3 (F-05 · Fechas sugeridas) pasando el evento
  /// con los bloques y decisiones tomadas.
  void _goToNextStep(Event event) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TemporalityScreen(
          user: widget.user,
          draft: event,
          baseEvent: widget.baseEvent,
          service: widget.datesService,
          eventsService: widget.eventsService,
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
              'Paso 2 de 3 · Bloques sugeridos',
              style: TextStyle(
                color: Color(0xFF737373),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: RecommendationPage(
        eventName: widget.draft.name,
        categoryLabel: widget.draft.category.label,
        loading: _loading,
        usesTypicalConfiguration: _usesTypicalConfiguration,
        noSuggestions: _noSuggestions,
        showMissingDecisions: _showMissingDecisions,
        blocks: _blocks,
        errorMessage: _loadError,
        saveError: _saveError,
        onRetry: _loadSuggestions,
        onAccept: (type) => _updateBlock(type, (block) => block.accept()),
        onEdit: _editBlock,
        onReject: (type) => _updateBlock(type, (block) => block.reject()),
        onBack: () => Navigator.of(context).pop(),
        onNext: _next,
      ),
    );
  }
}
