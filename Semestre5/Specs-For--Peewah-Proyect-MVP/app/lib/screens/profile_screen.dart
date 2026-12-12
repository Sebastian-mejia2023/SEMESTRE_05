import 'package:flutter/material.dart';

import 'package:app/components/member_avatar.dart';
import 'package:app/components/primary_button.dart';
import 'package:app/models/auth_user.dart';
import 'package:app/services/auth_service.dart';
import 'package:app/services/profile_service.dart';
import 'package:app/theme/app_colors.dart';

/// Perfil del miembro con su foto en Supabase Storage (F-09).
class ProfileScreen extends StatefulWidget {
  final AuthUser user;

  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  late AuthUser _user;
  bool _isLoading = true;
  bool _isUploading = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final user = await _authService.currentUser();
      if (!mounted) return;
      setState(() {
        _user = user ?? _user;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'No se pudo conectar. Revisa tu conexión';
      });
    }
  }

  Future<void> _changePhoto() async {
    final image = await _profileService.pickImage();
    if (image == null || !mounted) return;
    setState(() => _isUploading = true);
    try {
      final user = await _profileService.uploadAvatar(_user, image);
      if (!mounted) return;
      setState(() {
        _user = user;
        _isUploading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo subir la foto. Intenta de nuevo')),
      );
    }
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.gray600, fontSize: 14),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              buttonKey: const Key('retry_profile_button'),
              label: 'Reintentar',
              onPressed: _loadProfile,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfile() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: MemberAvatar(
                  name: _user.name,
                  imageUrl: _profileService.avatarUrl(_user),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _user.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _user.email,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.gray600, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                '${_user.organizationName} · ${_user.isAdmin ? 'Administrador' : 'Colaborador'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.gray500, fontSize: 13),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                buttonKey: const Key('change_photo_button'),
                label: _isUploading ? 'Subiendo foto…' : 'Cambiar foto',
                icon: Icons.photo_library_outlined,
                isLoading: _isUploading,
                isFullWidth: true,
                onPressed: _isUploading ? null : _changePhoto,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _buildError()
          : _buildProfile(),
    );
  }
}
