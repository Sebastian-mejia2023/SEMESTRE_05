import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'package:app/models/auth_user.dart';

/// Imagen escogida de la galería, lista para subir.
class PickedImage {
  final Uint8List bytes;
  final String extension;

  const PickedImage({required this.bytes, required this.extension});
}

/// Foto de perfil: la galería del dispositivo y el bucket avatars de Supabase Storage.
class ProfileService {
  final SupabaseClient _client;
  final ImagePicker _picker;

  ProfileService({SupabaseClient? client, ImagePicker? picker})
    : _client = client ?? Supabase.instance.client,
      _picker = picker ?? ImagePicker();

  static const bucket = 'avatars';

  Future<PickedImage?> pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      imageQuality: 80,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final name = file.name.toLowerCase();
    final extension = name.contains('.') ? name.split('.').last : 'jpg';
    return PickedImage(bytes: bytes, extension: extension);
  }

  Future<AuthUser> uploadAvatar(AuthUser user, PickedImage image) async {
    final extension = image.extension == 'jpg' ? 'jpeg' : image.extension;
    final path =
        '${user.userId}/${DateTime.now().millisecondsSinceEpoch}.${image.extension}';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          image.bytes,
          fileOptions: FileOptions(contentType: 'image/$extension'),
        );
    await _client
        .from('members')
        .update({'avatar_path': path})
        .eq('id', user.id);
    return user.copyWith(avatarPath: path);
  }

  String? avatarUrl(AuthUser user) {
    final path = user.avatarPath;
    if (path == null || path.isEmpty) return null;
    return _client.storage.from(bucket).getPublicUrl(path);
  }
}
