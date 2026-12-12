import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../models/auth_user.dart';
import '../models/event.dart';
import '../utils/date_formatters.dart';
import '../components/empty_state.dart';
import '../components/event_card.dart';
import '../components/status_badge.dart';
import '../components/primary_button.dart';
import '../components/secondary_button.dart';
import '../components/surface_card.dart';

class EventsPage extends StatelessWidget {
  final AuthUser user;
  final List<Event> events;
  final bool isLoading;
  final String? errorMessage;
  final Function() onRetry;
  final EventCategory? selectedCategory;
  final ValueChanged<EventCategory?> onCategoryChanged;
  final ValueChanged<Event> onEventTap;
  final ValueChanged<Event> onUseAsBase;
  final VoidCallback onNewEvent;
  final VoidCallback onLogout;
  final VoidCallback? onOpenGallery;

  const EventsPage({
    super.key,
    required this.user,
    required this.events,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.onEventTap,
    required this.onUseAsBase,
    required this.onNewEvent,
    required this.onLogout,
    this.onOpenGallery,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SessionCard(
                  user: user,
                  onLogout: onLogout,
                  onOpenGallery: onOpenGallery,
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Eventos de la organización',
                            style: TextStyle(
                              color: AppColors.black,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Consulta el historial y usa un evento como referencia.',
                            style: TextStyle(
                              color: AppColors.gray600,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    StatusBadge(
                      label: '${events.length} eventos',
                      filled: true,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _CategoryFilter(
                  selectedCategory: selectedCategory,
                  onChanged: onCategoryChanged,
                ),
                const SizedBox(height: 18),
                if (isLoading)
                  const _LoadingEvents()
                else if (errorMessage != null)
                  EmptyState(
                    key: const Key('events_error_state'),
                    icon: Icons.cloud_off_outlined,
                    title: errorMessage!,
                    message: 'Revisa tu conexión e inténtalo otra vez.',
                    action: PrimaryButton(
                      buttonKey: const Key('retry_events_button'),
                      onPressed: onRetry,
                      icon: Icons.refresh_rounded,
                      label: 'Reintentar',
                    ),
                  )
                else if (events.isEmpty)
                  EmptyState(
                    icon: Icons.event_busy_outlined,
                    title: selectedCategory == null
                        ? 'Tu organización todavía no tiene eventos'
                        : 'No hay eventos de este tipo',
                    message: selectedCategory == null
                        ? 'Cuando configures el primer evento, aparecerá en esta lista.'
                        : 'Prueba con otra categoría o vuelve a ver todos los eventos.',
                    action: user.isAdmin && selectedCategory == null
                        ? PrimaryButton(
                            buttonKey: const Key('empty_state_new_event'),
                            onPressed: onNewEvent,
                            icon: Icons.add_rounded,
                            label: 'Crear evento',
                          )
                        : null,
                  )
                else
                  _EventsGrid(
                    events: events,
                    canUseAsBase: user.isAdmin,
                    onEventTap: onEventTap,
                    onUseAsBase: onUseAsBase,
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final AuthUser user;
  final VoidCallback onLogout;
  final VoidCallback? onOpenGallery;

  const _SessionCard({
    required this.user,
    required this.onLogout,
    this.onOpenGallery,
  });

  @override
  Widget build(BuildContext context) {
    // Recuadro blanco del encabezado, del componente compartido.
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.gray100,
                child: Icon(
                  Icons.person_rounded,
                  color: AppColors.black,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${user.organizationName} · ${user.email}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.gray600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                key: const Key('user_role_badge'),
                label: user.isAdmin ? 'Administrador' : 'Colaborador',
                filled: user.isAdmin,
                icon: user.isAdmin
                    ? Icons.admin_panel_settings_outlined
                    : Icons.groups_2_outlined,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.end,
              children: [
                if (onOpenGallery != null)
                  SecondaryButton(
                    buttonKey: const Key('session_gallery_button'),
                    label: 'Galería',
                    icon: Icons.palette_outlined,
                    onPressed: onOpenGallery,
                  ),
                SecondaryButton(
                  buttonKey: const Key('logout_button'),
                  label: 'Cerrar sesión',
                  icon: Icons.logout_rounded,
                  onPressed: onLogout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  final EventCategory? selectedCategory;
  final ValueChanged<EventCategory?> onChanged;

  const _CategoryFilter({
    required this.selectedCategory,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'FILTRAR POR TIPO',
          style: TextStyle(
            color: AppColors.gray500,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              key: const Key('filter_all'),
              label: const Text('Todos'),
              selected: selectedCategory == null,
              onSelected: (_) => onChanged(null),
            ),
            for (final category in EventCategory.values)
              ChoiceChip(
                key: Key('filter_${category.name}'),
                label: Text(category.label),
                selected: selectedCategory == category,
                onSelected: (_) => onChanged(category),
              ),
          ],
        ),
      ],
    );
  }
}

class _EventsGrid extends StatelessWidget {
  final List<Event> events;
  final bool canUseAsBase;
  final ValueChanged<Event> onEventTap;
  final ValueChanged<Event> onUseAsBase;

  const _EventsGrid({
    required this.events,
    required this.canUseAsBase,
    required this.onEventTap,
    required this.onUseAsBase,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 3
            : constraints.maxWidth >= 680
            ? 2
            : 1;
        const spacing = 14.0;
        final itemWidth =
            (constraints.maxWidth - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final event in events)
              SizedBox(
                width: itemWidth,
                child: EventCard(
                  key: Key('event_card_${event.id}'),
                  name: event.name,
                  category: event.category.label,
                  modality: event.modality.label,
                  dateLabel: formatShortDate(event.date),
                  registrations: event.registrations,
                  estimatedAttendance: event.estimatedAttendees,
                  status: event.status.label,
                  baseEventName: event.baseEventName,
                  baseActionKey: Key('use_as_base_card_${event.id}'),
                  onTap: () => onEventTap(event),
                  onUseAsBase: canUseAsBase ? () => onUseAsBase(event) : null,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LoadingEvents extends StatelessWidget {
  const _LoadingEvents();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      key: Key('events_loading_state'),
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text(
              'Cargando eventos…',
              style: TextStyle(color: AppColors.gray600, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
