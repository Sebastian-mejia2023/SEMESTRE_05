import 'package:app/services/auth_service.dart';

/// Textos en español para cada error de sesión.
String authErrorMessage(Object error) {
  if (error is! AuthServiceException) return 'Algo salió mal. Intenta de nuevo';
  switch (error.error) {
    case AuthError.invalidCredentials:
      return 'Correo o contraseña incorrectos';
    case AuthError.emailNotConfirmed:
      return 'Confirma tu correo antes de iniciar sesión';
    case AuthError.emailInUse:
      return 'Ya existe una cuenta con ese correo';
    case AuthError.invalidEmail:
      return 'Escribe un correo válido';
    case AuthError.weakPassword:
      return 'La contraseña debe tener al menos 6 caracteres';
    case AuthError.noOrganization:
      return 'Tu cuenta no pertenece a ninguna organización';
    case AuthError.network:
      return 'No se pudo conectar. Revisa tu conexión';
    case AuthError.unknown:
      return 'Algo salió mal. Intenta de nuevo';
  }
}
