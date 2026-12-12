import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/data/mock_events.dart';
import 'package:app/models/auth_user.dart';
import 'package:app/models/event.dart';
import 'package:app/models/reminder.dart';
import 'package:app/screens/reminders_screen.dart';
import 'package:app/services/reminders_service.dart';
import '../../helpers/fake_reminders_service.dart';
import '../../helpers/test_users.dart';

final _today = DateUtils.dateOnly(DateTime.now());

/// Evento configurado que se celebra dentro de 7 días.
final _event = Event(
  id: 'evt-recordatorios',
  organizationId: mockOrganizationId,
  name: 'Congreso de prueba',
  category: EventCategory.congreso,
  modality: EventModality.presencial,
  estimatedAttendees: 50,
  date: _today.add(const Duration(days: 7)),
  status: EventStatus.configurado,
  registrationFields: const [],
  schedule: const [],
  tasks: const [],
  recommendation: const EventRecommendation(blocks: [], dates: []),
);

/// Recordatorio programado a `daysFromToday` días de hoy.
Reminder _reminder(String id, int daysFromToday) {
  final scheduled = _today.add(Duration(days: daysFromToday));
  return Reminder(
    suggestedDateId: id,
    daysBefore: _event.date.difference(scheduled).inDays,
    scheduledDate: scheduled,
  );
}

Widget _screen(FakeRemindersService service, {AuthUser user = mockAdminUser}) {
  return MaterialApp(
    home: RemindersScreen(user: user, event: _event, service: service),
  );
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

String _statusText(WidgetTester tester, int index) {
  return tester
      .widget<Text>(find.byKey(ValueKey('reminder_status_text_$index')))
      .data!;
}

void main() {
  group('Reminder.fromMap', () {
    test('usa los días finales y la fecha del evento menos esos días', () {
      final reminder = Reminder.fromMap({
        'id': 'r1',
        'type': 'reminder',
        'suggested_days_before': 7,
        'decision': 'edited',
        'final_days_before': 5,
        'reminder_sends': null,
      }, DateTime(2027, 3, 15));
      expect(reminder.daysBefore, 5);
      expect(reminder.scheduledDate, DateTime(2027, 3, 10));
      expect(reminder.status, ReminderStatus.pendiente);
    });

    test('lee el envío guardado', () {
      final reminder = Reminder.fromMap({
        'id': 'r1',
        'type': 'reminder',
        'suggested_days_before': 7,
        'decision': 'accepted',
        'final_days_before': 7,
        'reminder_sends': {
          'status': 'sent',
          'emails_sent': 9,
          'emails_failed': 1,
          'sent_at': '2027-03-08T15:00:00Z',
        },
      }, DateTime(2027, 3, 15));
      expect(reminder.status, ReminderStatus.enviado);
      expect(reminder.emailsSent, 9);
      expect(reminder.emailsFailed, 1);
    });
  });

  group('RemindersService.remindersFromRow', () {
    test('CA-2: un recordatorio rechazado no aparece', () {
      final reminders = RemindersService.remindersFromRow({
        'event_date': '2027-03-15',
        'recommendations': {
          'suggested_dates': [
            {
              'id': 'apertura',
              'type': 'opening',
              'suggested_days_before': 30,
              'decision': 'accepted',
              'final_days_before': 30,
            },
            {
              'id': 'r14',
              'type': 'reminder',
              'suggested_days_before': 14,
              'decision': 'rejected',
              'final_days_before': null,
            },
            {
              'id': 'r7',
              'type': 'reminder',
              'suggested_days_before': 7,
              'decision': 'accepted',
              'final_days_before': 7,
            },
          ],
        },
      });
      expect(reminders.map((r) => r.suggestedDateId), ['r7']);
      expect(reminders.single.scheduledDate, DateTime(2027, 3, 8));
    });
  });

  group('F-08 · Enviar recordatorios (RemindersScreen)', () {
    testWidgets('CA-1: enviar a 50 inscritos lo deja "Enviado" sin botón', (
      tester,
    ) async {
      final service = FakeRemindersService([_reminder('r-hoy', 0)]);
      await tester.pumpWidget(_screen(service));
      await tester.pumpAndSettle();

      expect(_statusText(tester, 0), 'Pendiente de enviar');
      await _tapKey(tester, 'send_reminder_0');

      expect(service.sentIds, ['r-hoy']);
      expect(_statusText(tester, 0), contains('50 enviados · 0 fallidos'));
      expect(find.byKey(const Key('send_reminder_0')), findsNothing);
    });

    testWidgets('CA-3: sin inscritos queda "Sin destinatarios"', (
      tester,
    ) async {
      final service = FakeRemindersService([
        _reminder('r-hoy', 0),
      ], recipients: 0);
      await tester.pumpWidget(_screen(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'send_reminder_0');

      expect(_statusText(tester, 0), 'Sin destinatarios');
      expect(find.byKey(const Key('send_reminder_0')), findsNothing);
    });

    testWidgets('CA-4: con 1 fallo de 10 queda con 9 enviados y 1 fallido', (
      tester,
    ) async {
      final service = FakeRemindersService(
        [_reminder('r-hoy', 0)],
        recipients: 10,
        failures: 1,
      );
      await tester.pumpWidget(_screen(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'send_reminder_0');

      expect(_statusText(tester, 0), contains('9 enviados · 1 fallido'));
    });

    testWidgets('CA-5: un recordatorio de dentro de 3 días no tiene botón', (
      tester,
    ) async {
      await tester.pumpWidget(
        _screen(FakeRemindersService([_reminder('r-futuro', 3)])),
      );
      await tester.pumpAndSettle();

      expect(_statusText(tester, 0), 'Programado');
      expect(find.byKey(const Key('send_reminder_0')), findsNothing);
    });

    testWidgets('CA-6: uno ya enviado muestra su resultado y no tiene botón', (
      tester,
    ) async {
      final sent = _reminder('r-enviado', 0).copyWith(
        status: ReminderStatus.enviado,
        emailsSent: 50,
        emailsFailed: 0,
        sentAt: _today,
      );
      await tester.pumpWidget(_screen(FakeRemindersService([sent])));
      await tester.pumpAndSettle();

      expect(_statusText(tester, 0), contains('50 enviados · 0 fallidos'));
      expect(find.byKey(const Key('send_reminder_0')), findsNothing);
    });

    testWidgets('CA-7: un colaborador ve el estado pero no el botón', (
      tester,
    ) async {
      await tester.pumpWidget(
        _screen(
          FakeRemindersService([_reminder('r-hoy', 0)]),
          user: mockCollaboratorUser,
        ),
      );
      await tester.pumpAndSettle();

      expect(_statusText(tester, 0), 'Pendiente de enviar');
      expect(find.byKey(const Key('send_reminder_0')), findsNothing);
    });

    testWidgets('A4: un día pasado sin enviar dice "No enviado" con botón', (
      tester,
    ) async {
      await tester.pumpWidget(
        _screen(FakeRemindersService([_reminder('r-pasado', -2)])),
      );
      await tester.pumpAndSettle();

      expect(_statusText(tester, 0), 'No enviado');
      expect(find.byKey(const Key('send_reminder_0')), findsOneWidget);
    });

    testWidgets('Error: si no sale ningún correo sigue pendiente y avisa', (
      tester,
    ) async {
      final service = FakeRemindersService(
        [_reminder('r-hoy', 0)],
        recipients: 3,
        failures: 3,
      );
      await tester.pumpWidget(_screen(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'send_reminder_0');

      expect(
        find.text('No se pudo enviar el recordatorio. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(_statusText(tester, 0), 'Pendiente de enviar');
      expect(find.byKey(const Key('send_reminder_0')), findsOneWidget);
    });

    testWidgets('Mientras envía, el botón dice "Enviando…"', (tester) async {
      final service = FakeRemindersService([_reminder('r-hoy', 0)])
        ..sendGate = Completer<void>();
      await tester.pumpWidget(_screen(service));
      await tester.pumpAndSettle();

      await _tapKey(tester, 'send_reminder_0');
      expect(find.text('Enviando…'), findsOneWidget);

      service.sendGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Enviando…'), findsNothing);
    });

    testWidgets('Sin conexión muestra el error y deja reintentar', (
      tester,
    ) async {
      final service = FakeRemindersService([
        _reminder('r-hoy', 0),
      ], failLoad: true);
      await tester.pumpWidget(_screen(service));
      await tester.pumpAndSettle();

      expect(
        find.text('No se pudieron cargar los recordatorios'),
        findsOneWidget,
      );

      service.failLoad = false;
      await _tapKey(tester, 'reminders_retry_button');
      expect(_statusText(tester, 0), 'Pendiente de enviar');
    });

    testWidgets('Sin recordatorios lo dice', (tester) async {
      await tester.pumpWidget(_screen(FakeRemindersService([])));
      await tester.pumpAndSettle();

      expect(find.text('Este evento no tiene recordatorios'), findsOneWidget);
    });
  });
}
