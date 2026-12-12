import 'package:equatable/equatable.dart';

/// Rol del usuario en la organización según la spec F-01 y modelo.md.
enum UserRole { administrador, colaborador }

/// Usuario con sesión: su cuenta de Auth, su miembro y su organización.
class AuthUser extends Equatable {
  final String id;
  final String userId;
  final String email;
  final String name;
  final String organizationId;
  final String organizationName;
  final UserRole role;
  final String? avatarPath;

  const AuthUser({
    required this.id,
    required this.userId,
    required this.email,
    required this.name,
    required this.organizationId,
    required this.organizationName,
    required this.role,
    this.avatarPath,
  });

  factory AuthUser.fromMap(Map<String, dynamic> member, String email) {
    final organization = member['organizations'] as Map<String, dynamic>?;
    return AuthUser(
      id: member['id'] as String,
      userId: member['user_id'] as String,
      email: email,
      name: member['name'] as String,
      organizationId: member['organization_id'] as String,
      organizationName: organization?['name'] as String? ?? '',
      role: member['role'] == 'administrator'
          ? UserRole.administrador
          : UserRole.colaborador,
      avatarPath: member['avatar_path'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'organization_id': organizationId,
      'role': isAdmin ? 'administrator' : 'collaborator',
      'avatar_path': avatarPath,
    };
  }

  AuthUser copyWith({
    String? id,
    String? userId,
    String? email,
    String? name,
    String? organizationId,
    String? organizationName,
    UserRole? role,
    String? avatarPath,
  }) {
    return AuthUser(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      name: name ?? this.name,
      organizationId: organizationId ?? this.organizationId,
      organizationName: organizationName ?? this.organizationName,
      role: role ?? this.role,
      avatarPath: avatarPath ?? this.avatarPath,
    );
  }

  bool get isAdmin => role == UserRole.administrador;
  bool get isCollaborator => role == UserRole.colaborador;

  @override
  List<Object?> get props => [
    id,
    userId,
    email,
    name,
    organizationId,
    organizationName,
    role,
    avatarPath,
  ];
}
