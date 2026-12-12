import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'package:app/models/auth_user.dart';

/// Por qué falló una operación de sesión.
enum AuthError {
  invalidCredentials,
  emailNotConfirmed,
  emailInUse,
  invalidEmail,
  weakPassword,
  noOrganization,
  network,
  unknown,
}

/// Error de sesión que las Screens traducen a un texto para el usuario.
class AuthServiceException implements Exception {
  final AuthError error;

  const AuthServiceException(this.error);

  @override
  String toString() => 'AuthServiceException($error)';
}

/// Única pieza que habla con Supabase Auth y con organizations y members.
class AuthService {
  final SupabaseClient _client;

  AuthService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  static const _memberColumns =
      'id, user_id, name, role, avatar_path, organization_id, organizations(name)';

  Future<AuthUser?> currentUser() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    try {
      return await _loadMember(user);
    } on AuthServiceException catch (e) {
      if (e.error == AuthError.noOrganization) return null;
      rethrow;
    }
  }

  Future<AuthUser> signIn(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) throw const AuthServiceException(AuthError.unknown);
      return await _loadMember(user);
    } on AuthServiceException {
      rethrow;
    } catch (e) {
      throw _translate(e);
    }
  }

  Future<AuthUser?> signUp({
    required String name,
    required String organizationName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) throw const AuthServiceException(AuthError.unknown);
      if (user.identities != null && user.identities!.isEmpty) {
        throw const AuthServiceException(AuthError.emailInUse);
      }

      final organization = await _client
          .from('organizations')
          .insert({'name': organizationName.trim()})
          .select('id')
          .single();
      await _client.from('members').insert({
        'organization_id': organization['id'],
        'user_id': user.id,
        'name': name.trim(),
        'role': 'administrator',
      });

      if (response.session == null) return null;
      return await _loadMember(user);
    } on AuthServiceException {
      rethrow;
    } catch (e) {
      throw _translate(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw _translate(e);
    }
  }

  Future<AuthUser> _loadMember(User user) async {
    Map<String, dynamic>? member;
    try {
      member = await _client
          .from('members')
          .select(_memberColumns)
          .eq('user_id', user.id)
          .maybeSingle();
    } catch (e) {
      throw _translate(e);
    }
    if (member == null) {
      await _client.auth.signOut();
      throw const AuthServiceException(AuthError.noOrganization);
    }
    return AuthUser.fromMap(member, user.email ?? '');
  }

  AuthServiceException _translate(Object error) {
    if (error is AuthRetryableFetchException) {
      return const AuthServiceException(AuthError.network);
    }
    if (error is AuthWeakPasswordException) {
      return const AuthServiceException(AuthError.weakPassword);
    }
    if (error is AuthException) {
      switch (error.code) {
        case 'invalid_credentials':
          return const AuthServiceException(AuthError.invalidCredentials);
        case 'email_not_confirmed':
          return const AuthServiceException(AuthError.emailNotConfirmed);
        case 'user_already_exists':
        case 'email_exists':
          return const AuthServiceException(AuthError.emailInUse);
        case 'weak_password':
          return const AuthServiceException(AuthError.weakPassword);
        case 'email_address_invalid':
        case 'validation_failed':
          return const AuthServiceException(AuthError.invalidEmail);
      }
      return const AuthServiceException(AuthError.unknown);
    }
    if (error is PostgrestException) {
      return const AuthServiceException(AuthError.unknown);
    }
    return const AuthServiceException(AuthError.network);
  }
}
