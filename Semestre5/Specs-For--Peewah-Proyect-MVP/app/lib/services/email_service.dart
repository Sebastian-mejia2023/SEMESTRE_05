import 'package:emailjs/emailjs.dart' as emailjs;

import 'package:app/models/event.dart';
import 'package:app/utils/date_formatters.dart';

/// Única pieza que habla con EmailJS (AD-02). Envía un correo de
/// recordatorio a un inscrito (F-08).
///
/// Las llaves no van en el código (AD-04): se leen de las variables que se
/// pasan al correr la app con --dart-define-from-file=env.json. Solo se usa
/// la public key, que es pública por diseño; la private key de EmailJS es
/// un secreto y no puede ir dentro de la app.
class EmailService {
  static const _publicKey = String.fromEnvironment('EMAILJS_PUBLIC_KEY');
  static const _serviceId = String.fromEnvironment('EMAILJS_SERVICE_ID');
  static const _templateId = String.fromEnvironment('EMAILJS_TEMPLATE_ID');

  const EmailService();

  /// Falso si falta alguna de las tres llaves en env.json.
  bool get isConfigured =>
      _publicKey.isNotEmpty && _serviceId.isNotEmpty && _templateId.isNotEmpty;

  /// Envía el recordatorio a un inscrito y dice si salió. No reintenta: un
  /// correo que falla se cuenta como fallido (F-08 A2).
  Future<bool> sendReminder({
    required String toEmail,
    required String toName,
    required Event event,
  }) async {
    try {
      await emailjs.send(
        _serviceId,
        _templateId,
        {
          'to_email': toEmail,
          'to_name': toName,
          'event_name': event.name,
          'event_date': formatLongDate(event.date),
          'event_modality': event.modality.label,
        },
        const emailjs.Options(publicKey: _publicKey),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
