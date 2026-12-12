import 'package:flutter/material.dart';

import 'package:app/pages/register_page.dart';
import 'package:app/services/auth_service.dart';
import 'package:app/utils/auth_messages.dart';

/// Registro de una organización nueva con su administrador (F-01, RF-16).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final AuthService _authService = AuthService();
  String _name = '';
  String _organizationName = '';
  String _email = '';
  String _password = '';
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  String? _validate() {
    if (_name.trim().isEmpty ||
        _organizationName.trim().isEmpty ||
        _email.trim().isEmpty ||
        _password.isEmpty) {
      return 'Completa todos los campos';
    }
    if (_password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    return null;
  }

  Future<void> _onRegister() async {
    final validationError = _validate();
    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final user = await _authService.signUp(
        name: _name,
        organizationName: _organizationName,
        email: _email,
        password: _password,
      );
      if (!mounted) return;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Te enviamos un correo para confirmar tu cuenta'),
          ),
        );
        Navigator.of(context).pop();
        return;
      }
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil('/eventos', (route) => false, arguments: user);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = authErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: RegisterPage(
        name: _name,
        organizationName: _organizationName,
        email: _email,
        password: _password,
        obscurePassword: _obscurePassword,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onNameChanged: (value) => setState(() => _name = value),
        onOrganizationNameChanged: (value) {
          setState(() => _organizationName = value);
        },
        onEmailChanged: (value) => setState(() => _email = value),
        onPasswordChanged: (value) => setState(() => _password = value),
        onTogglePassword: () {
          setState(() => _obscurePassword = !_obscurePassword);
        },
        onRegister: _onRegister,
        onBack: () => Navigator.of(context).pop(),
      ),
    );
  }
}
