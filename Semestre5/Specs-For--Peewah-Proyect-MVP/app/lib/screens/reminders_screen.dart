import 'package:flutter/material.dart';

import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/models/reminder.dart';
import 'package:app/pages/reminders_page.dart';
import 'package:app/services/reminders_service.dart';

/// Lo que viaja en `arguments` de la ruta `/recordatorios`.
class RemindersArgs {
  final AuthUser user;
  final Event event;

  /// Servicio para las pruebas; en la app va nulo y se usa el real.
  final RemindersService? service;

  const RemindersArgs({required this.user, required this.event, this.service});
}

/// Recordatorios de un evento configurado y su envío por correo (F-08).
/// Guarda la lista y cuál se está enviando; la página solo dibuja.
class RemindersScreen extends StatefulWidget {
  final AuthUser user;
  final Event event;

  /// Servicio que lee y envía los recordatorios. Si no llega, se usa el real.
  final RemindersService? service;

  const RemindersScreen({
    super.key,
    required this.user,
    required this.event,
    this.service,
  });

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  late final RemindersService _service = widget.service ?? RemindersService();
  var _loading = true;
  var _reminders = <Reminder>[];
  String? _loadError;
  String? _sendingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final reminders = await _service.fetchReminders(
        widget.user,
        widget.event,
      );
      if (!mounted) return;
      setState(() {
        _reminders = reminders;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'No se pudieron cargar los recordatorios';
      });
    }
  }

  Future<void> _send(Reminder reminder) async {
    // Un envío a la vez: mientras sale uno, los botones no hacen nada.
    if (_sendingId != null) return;
    setState(() => _sendingId = reminder.suggestedDateId);
    try {
      final updated = await _service.send(widget.user, widget.event, reminder);
      if (!mounted) return;
      setState(() {
        _sendingId = null;
        _reminders = [
          for (final r in _reminders)
            r.suggestedDateId == updated.suggestedDateId ? updated : r,
        ];
      });
    } on RemindersServiceException catch (e) {
      if (!mounted) return;
      setState(() => _sendingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (e.error) {
            RemindersError.noAccess =>
              'Solo un administrador puede enviar recordatorios.',
            RemindersError.notConfigured =>
              'El envío de correos no está configurado',
            RemindersError.notDue =>
              'Todavía no es el día de este recordatorio',
            RemindersError.alreadySent => 'Este recordatorio ya se envió',
            _ => 'No se pudo enviar el recordatorio. Intenta de nuevo.',
          }),
        ),
      );
      // Si ya se había enviado, se recarga para mostrar su estado real.
      if (e.error == RemindersError.alreadySent) await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() => _sendingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo enviar el recordatorio. Intenta de nuevo.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recordatorios')),
      body: RemindersPage(
        eventName: widget.event.name,
        eventDate: widget.event.date,
        loading: _loading,
        errorMessage: _loadError,
        reminders: _reminders,
        today: DateUtils.dateOnly(DateTime.now()),
        isAdmin: widget.user.isAdmin,
        sendingId: _sendingId,
        onSend: _send,
        onRetry: _load,
      ),
    );
  }
}
