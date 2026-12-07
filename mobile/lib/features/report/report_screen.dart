import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/services/api_client.dart';
import '../../data/services/ecopaz_api.dart';
import '../map/location_field.dart';

/// "Reporta basura": foto + tipo + ubicación (solo La Paz).
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _address = TextEditingController();

  String _category = WasteCategory.plastico.key;
  Uint8List? _photoBytes;
  String _photoMime = 'image/jpeg';
  LatLng? _location;
  String? _locationError;
  bool _sending = false;

  @override
  void dispose() {
    _description.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _choosePhotoSource() async {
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
    if (source == null) return;
    await _pickPhoto(source);
  }

  String _mimeFor(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoMime = _mimeFor(file.name);
      });
    } on Object {
      if (mounted) {
        showAppSnack(
          context,
          'No se pudo acceder a la cámara o galería. Revisa los permisos.',
          error: true,
        );
      }
    }
  }

  Future<void> _submit({bool confirmNew = false}) async {
    final location = _location;
    if (location == null) {
      setState(() => _locationError = 'Elige dónde está la basura.');
      return;
    }
    if (!isInsideLaPaz(location.latitude, location.longitude)) {
      setState(() => _locationError = 'La ubicación debe estar en La Paz.');
      return;
    }

    setState(() {
      _locationError = null;
      _sending = true;
    });

    try {
      final bytes = _photoBytes;
      await EcoPazApi.instance.createReport(
        category: _category,
        lat: location.latitude,
        lng: location.longitude,
        description: _description.text.trim(),
        address: _address.text.trim(),
        photoBase64:
            bytes == null ? null : 'data:$_photoMime;base64,${base64Encode(bytes)}',
        confirmNew: confirmNew,
      );
      if (!mounted) return;
      // El botón deja de girar ANTES de mostrar el aviso de éxito.
      setState(() => _sending = false);
      await _showSuccess();
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      if (e.code == 'DUPLICATE') {
        await _handleDuplicate(e);
        return;
      }
      showAppSnack(context, e.message, error: true);
    } on Object {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnack(context, 'No se pudo enviar el reporte. Intenta de nuevo.', error: true);
    }
  }

  /// Ya hay un reporte parecido muy cerca: se ofrece apoyarlo en vez de duplicarlo.
  Future<void> _handleDuplicate(ApiException e) async {
    final details = e.details ?? const <String, dynamic>{};
    final reportId = details['reportId'] as String?;
    final meters = (details['distanceMeters'] as num?)?.toInt() ?? 0;
    final supports = (details['supportCount'] as num?)?.toInt() ?? 0;

    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF063D24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: AppColors.outline, width: 2.5),
        ),
        icon: const Icon(Icons.content_copy_rounded, color: AppColors.warning, size: 44),
        title: Text(
          'Ya existe un reporte aquí',
          textAlign: TextAlign.center,
          style: AppText.arvo(size: 19, weight: FontWeight.w700),
        ),
        content: Text(
          'Hay un reporte abierto del mismo tipo a $meters m de este lugar'
          '${supports > 0 ? ' (ya lo apoyan $supports vecinos)' : ''}.\n\n'
          '¿Es el mismo problema? Si lo apoyas, sube su prioridad sin duplicarlo.',
          textAlign: TextAlign.center,
          style: AppText.arvo(size: 14, height: 1.35),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        actions: [
          if (reportId != null)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('support'),
              child: Text(
                'Es el mismo: apoyarlo',
                style: AppText.arvo(size: 15, weight: FontWeight.w700, color: AppColors.accent),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('new'),
            child: Text('No es el mismo', style: AppText.arvo(size: 14)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Cancelar', style: AppText.arvo(size: 14, color: AppColors.navInactive)),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;

    if (choice == 'new') {
      await _submit(confirmNew: true);
      return;
    }
    if (choice == 'support' && reportId != null) {
      setState(() => _sending = true);
      try {
        await EcoPazApi.instance.supportReport(reportId);
        if (!mounted) return;
        setState(() => _sending = false);
        showAppSnack(context, '¡Gracias! Sumaste tu apoyo a ese reporte.');
        Navigator.of(context).pop();
      } on ApiException catch (err) {
        if (!mounted) return;
        setState(() => _sending = false);
        showAppSnack(context, err.message, error: true);
      } on Object {
        if (!mounted) return;
        setState(() => _sending = false);
        showAppSnack(context, 'No se pudo registrar tu apoyo.', error: true);
      }
    }
  }

  Future<void> _showSuccess() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF063D24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: AppColors.outline, width: 2.5),
        ),
        icon: const Icon(Icons.check_circle_rounded,
            color: AppColors.accent, size: 56),
        title: Text(
          '¡Reporte enviado!',
          textAlign: TextAlign.center,
          style: AppText.arvo(size: 20, weight: FontWeight.w700),
        ),
        content: Text(
          'Gracias por ayudar a mantener limpia La Paz. Te avisaremos cuando se atienda.',
          textAlign: TextAlign.center,
          style: AppText.arvo(size: 14),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Aceptar',
              style: AppText.arvo(
                size: 16,
                weight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Reporta basura',
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            FormSection(
              title: 'Foto (opcional)',
              child: _PhotoPicker(
                bytes: _photoBytes,
                onTap: _choosePhotoSource,
                onRemove: () => setState(() => _photoBytes = null),
              ),
            ),
            FormSection(
              title: 'Tipo de residuo',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in WasteCategory.reportable)
                    AppChoiceChip(
                      label: c.label,
                      icon: c.icon,
                      selected: _category == c.key,
                      onSelected: (_) => setState(() => _category = c.key),
                    ),
                ],
              ),
            ),
            FormSection(
              title: 'Ubicación en La Paz',
              errorText: _locationError,
              child: LocationField(
                location: _location,
                onChanged: (point) => setState(() {
                  _location = point;
                  _locationError = null;
                }),
              ),
            ),
            FormSection(
              title: 'Detalles',
              child: Column(
                children: [
                  TextField(
                    controller: _address,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppText.arvo(size: 15),
                    decoration: AppInputs.decoration(
                      'Dirección o referencia (opcional)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _description,
                    maxLength: 300,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppText.arvo(size: 15),
                    decoration: AppInputs.decoration(
                      'Descripción (opcional)',
                      hint: 'Ej: bolsas acumuladas en la esquina',
                    ),
                  ),
                ],
              ),
            ),
            PrimaryButton(
              label: 'Enviar reporte',
              icon: Icons.send_rounded,
              loading: _sending,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.bytes,
    required this.onTap,
    required this.onRemove,
  });

  final Uint8List? bytes;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final data = bytes;
    if (data == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          height: 130,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(30),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white54, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add_a_photo_rounded, size: 38, color: Colors.white70),
              const SizedBox(height: 8),
              Text(
                'Tomar o elegir una foto',
                style: AppText.arvo(size: 14, color: Colors.white70),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.memory(
            data,
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            children: [
              _RoundAction(icon: Icons.edit_rounded, tooltip: 'Cambiar', onTap: onTap),
              const SizedBox(width: 8),
              _RoundAction(
                icon: Icons.close_rounded,
                tooltip: 'Quitar',
                onTap: onRemove,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withAlpha(150),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white, size: 20),
        onPressed: onTap,
      ),
    );
  }
}
