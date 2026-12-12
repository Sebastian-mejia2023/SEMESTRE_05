import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:track_app/components/signup_form.dart';
import 'package:track_app/models/profile.dart';
import 'package:track_app/services/auth_service.dart';
import 'package:track_app/services/profile_service.dart';

/// Screen to create an account and its profile.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  String _error = '';

  Future<void> _signup(String name, String email, String password) async {
    try {
      final id = await _authService.signUp(email, password);
      await _profileService.createProfile(
        Profile(id: id, name: name, email: email),
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on AuthException catch (error) {
      setState(() {
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SignupForm(
                onSignup: (name, email, password) =>
                    _signup(name, email, password),
              ),
              Text(
                _error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
