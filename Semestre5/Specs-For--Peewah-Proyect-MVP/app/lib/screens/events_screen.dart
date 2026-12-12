import 'package:flutter/material.dart';

import '../components/confirm_dialog.dart';
import '../components/primary_button.dart';
import '../models/auth_user.dart';
import '../models/event.dart';
import '../pages/events_page.dart';
import '../services/auth_service.dart';
import '../services/events_service.dart';
import '../services/recommendations_service.dart';
import '../services/suggested_dates_service.dart';
import 'event_detail_screen.dart';
import 'new_event_screen.dart';

/// Screen anfitriona del listado de eventos (F-02).
/// Es la única dueña de la lista de eventos: la guarda en su estado, se la
/// pasa a las demás pantallas por el constructor y recibe los cambios
/// (crear, editar y eliminar) por las funciones que les entrega.
class EventsScreen extends StatefulWidget {
  final AuthUser user;
  final EventsService? service;
  final RecommendationsService? recommendationsService;

  /// Servicio de fechas del paso 3 (F-05). Si no llega, se usa el real.
  final SuggestedDatesService? suggestedDatesService;

  const EventsScreen({
    super.key,
    required this.user,
    this.service,
    this.recommendationsService,
    this.suggestedDatesService,
  });

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  late final EventsService _service = widget.service ?? EventsService();
  EventCategory? _selectedCategory;
  List<Event> _events = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final events = await _service.fetchEvents(widget.user);
      if (!mounted) return;
      setState(() {
        _events = events;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'No se pudieron cargar los eventos';
      });
    }
  }

  List<Event> get _visibleEvents {
    final events = _events
        .where(
          (event) =>
              _selectedCategory == null || event.category == _selectedCategory,
        )
        .toList();
    events.sort((a, b) => b.date.compareTo(a.date));
    return events;
  }

  void _onEventCreated(Event newEvent) {
    setState(() {
      _events.removeWhere((e) => e.id == newEvent.id);
      _events.insert(0, newEvent);
    });

    // Cierra el asistente y abre el detalle del evento recién creado desde
    // esta Screen. Así ese detalle queda conectado con esta lista y, si se
    // edita o se elimina el evento, la lista se actualiza.
    Navigator.of(context).popUntil((route) => route.isFirst);
    _openDetail(newEvent);
  }

  void _onEventUpdated(Event updatedEvent) {
    setState(() {
      final index = _events.indexWhere((e) => e.id == updatedEvent.id);
      if (index != -1) {
        _events[index] = updatedEvent;
      } else {
        _events.insert(0, updatedEvent);
      }
    });
  }

  void _onEventDeleted(String eventId) {
    setState(() {
      _events.removeWhere((e) => e.id == eventId);
    });
  }

  void _openDetail(Event event) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailScreen(
          event: event,
          user: widget.user,
          service: _service,
          recommendationsService: widget.recommendationsService,
          suggestedDatesService: widget.suggestedDatesService,
          // La lista baja por el constructor, por si se usa el evento como
          // base. Va como copia de solo lectura: solo esta Screen la cambia.
          events: List.unmodifiable(_events),
          onEventCreated: _onEventCreated,
          onEventUpdated: _onEventUpdated,
          onEventDeleted: _onEventDeleted,
        ),
      ),
    );
  }

  void _openNewEvent({Event? baseEvent}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewEventScreen(
          user: widget.user,
          // La lista baja por el constructor: de ella salen los eventos que
          // se pueden usar como base y el historial de las sugerencias. Va
          // como copia de solo lectura: solo esta Screen la cambia.
          events: List.unmodifiable(_events),
          baseEvent: baseEvent,
          onEventCreated: _onEventCreated,
          service: _service,
          recommendationsService: widget.recommendationsService,
          suggestedDatesService: widget.suggestedDatesService,
        ),
      ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Eventos'),
            Text(
              widget.user.organizationName,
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
            key: const Key('open_profile_button'),
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Mi perfil',
            onPressed: () => Navigator.of(
              context,
            ).pushNamed('/perfil', arguments: widget.user),
          ),
          IconButton(
            key: const Key('open_gallery_button'),
            icon: const Icon(Icons.palette_outlined),
            tooltip: 'Galería de componentes',
            onPressed: () => Navigator.of(context).pushNamed('/galeria'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: EventsPage(
        user: widget.user,
        events: _visibleEvents,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onRetry: _loadEvents,
        selectedCategory: _selectedCategory,
        onCategoryChanged: (category) {
          setState(() => _selectedCategory = category);
        },
        onEventTap: _openDetail,
        onUseAsBase: (event) => _openNewEvent(baseEvent: event),
        onNewEvent: _openNewEvent,
        onLogout: _confirmLogout,
        onOpenGallery: () => Navigator.of(context).pushNamed('/galeria'),
      ),
      bottomNavigationBar: widget.user.isAdmin
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: PrimaryButton(
                  buttonKey: const Key('new_event_button'),
                  onPressed: _openNewEvent,
                  icon: Icons.add_rounded,
                  label: 'Crear evento',
                  isFullWidth: true,
                ),
              ),
            )
          : null,
    );
  }
}
