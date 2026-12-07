import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_theme.dart';

class PhotoException implements Exception {
  const PhotoException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Foto elegida, lista para enviar al backend.
class PickedPhoto {
  const PickedPhoto(this.bytes, this.mime);

  final Uint8List bytes;
  final String mime;

  String get dataUri => 'data:$mime;base64,${base64Encode(bytes)}';
}

/// Cámara o galería con un solo llamado.
class PhotoHelper {
  PhotoHelper._();

  static final ImagePicker _picker = ImagePicker();

  static String _mimeFor(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  /// Pregunta cámara o galería. Devuelve `null` si el usuario cancela.
  /// Lanza [PhotoException] si no se puede acceder.
  static Future<PickedPhoto?> pick(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: const Color(0xFF063D24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: Colors.white),
              title: Text('Tomar foto', style: AppText.arvo(size: 16)),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: Colors.white),
              title: Text('Elegir de la galería', style: AppText.arvo(size: 16)),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return null;

    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      return PickedPhoto(bytes, _mimeFor(file.name));
    } on Object {
      throw const PhotoException(
        'No se pudo acceder a la cámara o galería. Revisa los permisos.',
      );
    }
  }
}
