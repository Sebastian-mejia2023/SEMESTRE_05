import 'package:flutter/material.dart';

/// Round avatar: the photo if there is one, the initial of the name if not.
class ProfileAvatar extends StatelessWidget {
  final String name;
  final String? avatarUrl;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFE8DEF8),
      foregroundImage: avatarUrl == null ? null : NetworkImage(avatarUrl!),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.9,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF6750A4),
        ),
      ),
    );
  }
}
