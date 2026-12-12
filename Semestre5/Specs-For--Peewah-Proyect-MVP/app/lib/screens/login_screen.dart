import 'package:flutter/material.dart';

import 'package:app/pages/login_page.dart';
import 'package:app/services/auth_service.dart';
import 'package:app/utils/auth_messages.dart';

/// Inicio de sesión con Supabase Auth (F-01); guarda el formulario y el estado de carga.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  String _email = '';
  String _password = '';
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _onLogin() async {
    if (_email.trim().isEmpty || _password.isEmpty) {
      setState(() => _errorMessage = 'Escribe tu correo y tu contraseña');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final user = await _authService.signIn(_email, _password);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/eventos', arguments: user);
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
      body: LoginPage(
        email: _email,
        password: _password,
        obscurePassword: _obscurePassword,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onEmailChanged: (value) => setState(() => _email = value),
        onPasswordChanged: (value) => setState(() => _password = value),
        onTogglePassword: () {
          setState(() => _obscurePassword = !_obscurePassword);
        },
        onLogin: _onLogin,
        onRegister: () => Navigator.of(context).pushNamed('/registro'),
      ),
    );
  }
}
