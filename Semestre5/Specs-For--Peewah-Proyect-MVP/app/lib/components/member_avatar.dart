import 'package:flutter/material.dart';

import 'package:app/theme/app_colors.dart';

/// Foto de perfil redonda; sin foto o si no carga, muestra las iniciales.
class MemberAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double size;

  const MemberAvatar({
    super.key,
    required this.name,
    required this.imageUrl,
    this.size = 112,
  });

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = words.take(2).map((w) => w[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }

  Widget _buildInitials() {
    return Center(
      key: const Key('avatar_initials'),
      child: Text(
        _initials,
        style: TextStyle(
          color: AppColors.black,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(color: AppColors.gray200),
      ),
      child: imageUrl == null
          ? _buildInitials()
          : Image.network(
              imageUrl!,
              key: const Key('avatar_image'),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildInitials(),
            ),
    );
  }
}
