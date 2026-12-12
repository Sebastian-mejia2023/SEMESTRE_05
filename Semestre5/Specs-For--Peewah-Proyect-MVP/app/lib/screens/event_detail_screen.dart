import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/events_service.dart';
import '../services/recommendations_service.dart';
import '../services/reminders_service.dart';
import '../services/suggested_dates_service.dart';
import '../components/confirm_dialog.dart';
import '../components/primary_button.dart';
import '../models/auth_user.dart';
import '../models/event.dart';
import '../pages/event_detail_page.dart';
import 'new_event_screen.dart';
import 'reminders_screen.dart';

/// Screen anfitriona del detalle de un evento (F-07).
/// Mantiene el evento en su estado interno, permite editarlo y eliminarlo
/// con reflejo inmediato en el detalle y en la lista de eventos.
class EventDetailScreen extends StatefulWidget {
  final Event event;
  final AuthUser user;

  /// Eventos de la organización, que llegan desde EventsScreen. Se usan para
  /// elegir un evento base al usar este evento como referencia.
  final List<Event> events;
  // Notifica al listado al confirmar un evento creado desde este detalle.
  final ValueChanged<Event>? onEventCreated;
  final ValueChanged<Event>? onEventUpdated;
  final ValueChanged<String>? onEventDeleted;
  final EventsService? service;
  final RecommendationsService? recommendationsService;

  /// Servicio de fechas del paso 3 (F-05). Si no llega, se usa el real.
  final SuggestedDatesService? suggestedDatesService;

  /// Servicio de recordatorios (F-08). Si no llega, se usa el real.
  final RemindersService? remindersService;

  const EventDetailScreen({
    super.key,
    required this.event,
    required this.user,
    required this.events,
    this.service,
    this.recommendationsService,
    this.suggestedDatesService,
    this.remindersService,
    this.onEventCreated,
    this.onEventUpdated,
    this.onEventDeleted,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late final EventsService _service = widget.service ?? EventsService();
  late Event _currentEvent;
  bool _isLoading = true;
  bool _noAccess = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _currentEvent = widget.event;
    _loadEvent();
  }

  Future<void> _loadEvent() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final event = await _service.fetchEvent(widget.event.id, widget.user);
      if (!mounted) return;
      setState(() {
        _currentEvent = event;
        _isLoading = false;
      });
    } on EventsServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _noAccess = e.error == EventsError.noAccess;
        if (e.error == EventsError.network || e.error == EventsError.unknown) {
          _errorMessage = 'No se pudo cargar el evento';
        }
      });
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo guardar. Intenta de nuevo')),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await ConfirmDialog.show(
      context: context,
      title: '¿Cerrar sesión?',
      message: 'Al salir, nadie más podrá ver los datos de tu organización desde este dispositivo.',
      confirmLabel: 'Cerrar sesión',
      cancelLabel: 'Cancelar',
      confirmKey: const Key('confirm_logout_button'),
    );

    if (shouldLogout != true) return;
    try {
      await AuthService().signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo conectar. Revisa tu conexión')),
      );
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  /// Abre los recordatorios del evento (F-08).
  void _openReminders() {
    Navigator.of(context).pushNamed(
      '/recordatorios',
      arguments: RemindersArgs(
        user: widget.user,
        event: _currentEvent,
        service: widget.remindersService,
      ),
    );
  }

  void _useAsBase() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewEventScreen(
          user: widget.user,
          events: widget.events,
          baseEvent: _currentEvent,
          onEventCreated: widget.onEventCreated,
          service: _service,
          recommendationsService: widget.recommendationsService,
          suggestedDatesService: widget.suggestedDatesService,
        ),
      ),
    );
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<Event>(
      MaterialPageRoute(
        builder: (_) =>
            NewEventScreen(
              user: widget.user,
              events: widget.events,
              eventToEdit: _currentEvent,
              service: _service,
            ),
      ),
    );

    if (updated == null || !mounted) return;
    try {
      await _service.updateEvent(widget.user, updated);
    } catch (_) {
      if (!mounted) return;
      _showSaveError();
      return;
    }
    if (mounted) {
      setState(() {
        _currentEvent = updated;
      });
      widget.onEventUpdated?.call(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Evento actualizado'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: '¿Eliminar este evento?',
      message:
          '¿Estás seguro de que deseas eliminar "${_currentEvent.name}"? Esta acción no se puede deshacer y el evento desaparecerá de la lista.',
      confirmLabel: 'Eliminar',
      cancelLabel: 'Cancelar',
      isDestructive: true,
      confirmKey: const Key('confirm_delete_event_button'),
      cancelKey: const Key('cancel_delete_event_button'),
    );

    if (confirmed != true || !mounted) return;
    try {
      await _service.deleteEvent(_currentEvent.id);
    } catch (_) {
      if (!mounted) return;
      _showSaveError();
      return;
    }
    if (mounted) {
      widget.onEventDeleted?.call(_currentEvent.id);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Evento eliminado'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasAccess =
        !_noAccess && _currentEvent.organizationId == widget.user.organizationId;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Detalle del evento'),
            Text(
              _currentEvent.category.label,
              style: const TextStyle(
                color: Color(0xFF737373),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('logout_button'),
            onPressed: _confirmLogout,
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout_rounded, size: 20),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _isLoading
          ? const _LoadingEvent()
          : _errorMessage != null
          ? _LoadError(message: _errorMessage!, onRetry: _loadEvent)
          : hasAccess
          ? EventDetailPage(
              event: _currentEvent,
              user: widget.user,
              onUseAsBase: _useAsBase,
              onEdit: _openEdit,
              onDelete: _confirmDelete,
              onOpenReminders: _openReminders,
            )
          : const _AccessDenied(),
    );
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 42,
              color: Color(0xFF737373),
            ),
            SizedBox(height: 12),
            Text(
              'No tienes acceso a este evento',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF000000),
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'El evento pertenece a otra organización.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF737373), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingEvent extends StatelessWidget {
  const _LoadingEvent();

  @override
  Widget build(BuildContext context) {
    return const Center(
      key: Key('event_loading_state'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text(
            'Cargando el evento…',
            style: TextStyle(color: Color(0xFF737373), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final String message;
  final Function() onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('event_error_state'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF000000),
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              buttonKey: const Key('retry_event_button'),
              onPressed: onRetry,
              icon: Icons.refresh_rounded,
              label: 'Reintentar',
            ),
          ],
        ),
      ),
    );
  }
}
