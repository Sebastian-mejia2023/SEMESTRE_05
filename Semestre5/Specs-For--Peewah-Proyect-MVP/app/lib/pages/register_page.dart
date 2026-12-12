import 'package:flutter/material.dart';

import 'package:app/components/app_text_field.dart';
import 'package:app/components/primary_button.dart';
import 'package:app/components/surface_card.dart';
import 'package:app/theme/app_colors.dart';

/// Formulario de registro de una organización nueva (F-01); el estado vive en RegisterScreen.
class RegisterPage extends StatelessWidget {
  final String name;
  final String organizationName;
  final String email;
  final String password;
  final bool obscurePassword;
  final bool isLoading;
  final String? errorMessage;
  final Function(String) onNameChanged;
  final Function(String) onOrganizationNameChanged;
  final Function(String) onEmailChanged;
  final Function(String) onPasswordChanged;
  final Function() onTogglePassword;
  final Function() onRegister;
  final Function() onBack;

  const RegisterPage({
    super.key,
    required this.name,
    required this.organizationName,
    required this.email,
    required this.password,
    required this.obscurePassword,
    required this.isLoading,
    required this.errorMessage,
    required this.onNameChanged,
    required this.onOrganizationNameChanged,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onTogglePassword,
    required this.onRegister,
    required this.onBack,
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
                const Text(
                  'Crea la cuenta de tu organización',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Quedarás como administrador de la organización',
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
                        fieldKey: const Key('register_name_input'),
                        initialValue: name,
                        enabled: !isLoading,
                        textInputAction: TextInputAction.next,
                        onChanged: onNameChanged,
                        labelText: 'Tu nombre',
                        prefixIcon: Icons.person_outline,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        fieldKey: const Key('register_organization_input'),
                        initialValue: organizationName,
                        enabled: !isLoading,
                        textInputAction: TextInputAction.next,
                        onChanged: onOrganizationNameChanged,
                        labelText: 'Nombre de la organización',
                        prefixIcon: Icons.apartment_outlined,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        fieldKey: const Key('register_email_input'),
                        initialValue: email,
                        enabled: !isLoading,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onChanged: onEmailChanged,
                        labelText: 'Correo electrónico',
                        hintText: 'tu.correo@organizacion.com',
                        prefixIcon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        fieldKey: const Key('register_password_input'),
                        initialValue: password,
                        enabled: !isLoading,
                        obscureText: obscurePassword,
                        textInputAction: TextInputAction.done,
                        onChanged: onPasswordChanged,
                        labelText: 'Contraseña',
                        hintText: 'Al menos 6 caracteres',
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
                          key: const Key('register_error_text'),
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      PrimaryButton(
                        buttonKey: const Key('register_button'),
                        label: isLoading ? 'Creando cuenta…' : 'Crear cuenta',
                        isLoading: isLoading,
                        isFullWidth: true,
                        onPressed: isLoading ? null : onRegister,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  key: const Key('back_to_login_button'),
                  onPressed: isLoading ? null : onBack,
                  child: const Text('Ya tengo cuenta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
