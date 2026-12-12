import 'package:flutter/material.dart';

import 'package:app/components/app_text_field.dart';
import 'package:app/components/primary_button.dart';
import 'package:app/components/surface_card.dart';
import 'package:app/theme/app_colors.dart';

/// Formulario de inicio de sesión (F-01); el estado vive en LoginScreen.
class LoginPage extends StatelessWidget {
  final String email;
  final String password;
  final bool obscurePassword;
  final bool isLoading;
  final String? errorMessage;
  final Function(String) onEmailChanged;
  final Function(String) onPasswordChanged;
  final Function() onTogglePassword;
  final Function() onLogin;
  final Function() onRegister;

  const LoginPage({
    super.key,
    required this.email,
    required this.password,
    required this.obscurePassword,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onTogglePassword,
    required this.isLoading,
    required this.errorMessage,
    required this.onLogin,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.gray200),
                    ),
                    child: const Icon(
                      Icons.event_note_rounded,
                      size: 38,
                      color: AppColors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Recomendador de Eventos',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ingresa con la cuenta de tu organización',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.gray600,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                SurfaceCard(
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppTextField(
                        fieldKey: const Key('email_input'),
                        initialValue: email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        enabled: !isLoading,
                        onChanged: onEmailChanged,
                        labelText: 'Correo electrónico',
                        hintText: 'tu.correo@organizacion.com',
                        prefixIcon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        fieldKey: const Key('password_input'),
                        initialValue: password,
                        obscureText: obscurePassword,
                        textInputAction: TextInputAction.done,
                        enabled: !isLoading,
                        onChanged: onPasswordChanged,
                        labelText: 'Contraseña',
                        hintText: '••••••••',
                        prefixIcon: Icons.lock_outline,
                        suffixIcon: IconButton(
                          tooltip: obscurePassword
                              ? 'Mostrar contraseña'
                              : 'Ocultar contraseña',
                          onPressed: onTogglePassword,
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      if (errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          errorMessage!,
                          key: const Key('login_error_text'),
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      PrimaryButton(
                        buttonKey: const Key('login_button'),
                        label: isLoading ? 'Iniciando sesión…' : 'Iniciar sesión',
                        isLoading: isLoading,
                        isFullWidth: true,
                        onPressed: isLoading ? null : onLogin,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      '¿Tu organización no tiene cuenta?',
                      style: TextStyle(color: AppColors.gray600, fontSize: 13),
                    ),
                    TextButton(
                      key: const Key('open_register_button'),
                      onPressed: isLoading ? null : onRegister,
                      child: const Text('Crear cuenta'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
