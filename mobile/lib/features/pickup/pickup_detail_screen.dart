import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/photo_helper.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/history_timeline.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/stars.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/auth_user.dart';
import '../../data/models/pickup.dart';
import '../../data/services/api_client.dart';
import '../../data/services/auth_session.dart';
import '../../data/services/ecopaz_api.dart';
import '../../data/services/location_service.dart';
import '../map/la_paz_map.dart';
import '../map/map_markers.dart';
import '../reports/review_sheet.dart';
import '../staff/operator_picker.dart';

/// Detalle de una solicitud de recolección.
class PickupDetailScreen extends StatefulWidget {
  const PickupDetailScreen({super.key, required this.pickupId});

  final String pickupId;

  @override
  State<PickupDetailScreen> createState() => _PickupDetailScreenState();
}

class _PickupDetailScreenState extends State<PickupDetailScreen> {
  final EcoPazApi _api = EcoPazApi.instance;

  Pickup? _pickup;
  String? _error;
  bool _busy = false;
  MapOptions? _mapOptions;

  AuthUser? get _me => AuthSession.user.value;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await _api.pickupDetail(widget.pickupId);
      if (!mounted) return;
      setState(() {
        _pickup = p;
        _error = null;
        _mapOptions ??= LaPazMap.miniOptions(LatLng(p.lat, p.lng));
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_pickup == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _run(Future<Pickup> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() => _pickup = updated);
      if (success != null) showAppSnack(context, success);
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      helpText: 'Fecha de recolección',
    );
    return date == null ? null : toApiDate(date);
  }

  Future<void> _claim(Pickup p) async {
    final date = await _pickDate();
    if (date == null) return;
    await _run(
      () => _api.claimPickup(p.id, date),
      success: 'Recolección programada para ${formatDate(date)}.',
    );
  }

  Future<void> _assign(Pickup p) async {
    final op = await pickOperator(context);
    if (op == null || !mounted) return;
    final date = await _pickDate();
    if (date == null) return;
    await _run(
      () => _api.assignPickup(p.id, op.id, date),
      success: 'Asignada a ${op.name} para el ${formatDate(date)}.',
    );
  }

  Future<void> _complete(Pickup p) async {
    PickedPhoto? photo;
    try {
      photo = await PhotoHelper.pick(context);
    } on PhotoException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
      return;
    }
    if (photo == null || !mounted) return;
    final dataUri = photo.dataUri;

    setState(() => _busy = true);
    double? lat;
    double? lng;
    try {
      final pos = await LocationService.current();
      lat = pos.latitude;
      lng = pos.longitude;
    } on LocationException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (lat == null || lng == null) return;
    final latitude = lat;
    final longitude = lng;
    await _run(
      () => _api.completePickup(p.id, lat: latitude, lng: longitude, photoBase64: dataUri),
      success: 'Recolección registrada. El vecino podrá calificarla.',
    );
  }

  Future<void> _cancel(Pickup p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF063D24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.outline, width: 2.5),
        ),
        title: Text('¿Cancelar la solicitud?', style: AppText.arvo(size: 18, weight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('No', style: AppText.arvo(size: 14)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Sí, cancelar',
              style: AppText.arvo(size: 14, weight: FontWeight.w700, color: AppColors.accent),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => _api.cancelPickup(p.id), success: 'Solicitud cancelada.');
  }

  Future<void> _review(Pickup p) async {
    final res = await showReviewSheet(context, title: 'Califica el servicio', askResolved: false);
    if (res == null) return;
    await _run(
      () => _api.reviewPickup(p.id, stars: res.stars, tags: res.tags, comment: res.comment),
      success: '¡Gracias por tu calificación!',
    );
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Detalle de recolección', child: _body());
  }

  Widget _body() {
    final p = _pickup;
    if (p == null) {
      if (_error != null) {
        return ErrorView(
          message: _error!,
          onRetry: () {
            setState(() => _error = null);
            _load();
          },
        );
      }
      return const LoadingView();
    }

    final options = _mapOptions;
    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          _header(p),
          const SizedBox(height: 16),
          if (p.evidenceFullUrl != null) ...[
            Text('Foto de la recolección', style: AppText.arvo(size: 14, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(
                p.evidenceFullUrl!,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (options != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 160,
                child: FlutterMap(
                  options: options,
                  children: [
                    LaPazMap.tileLayer(),
                    MarkerLayer(markers: [pinMarker(LatLng(p.lat, p.lng), const Color(0xFF1E88E5))]),
                    LaPazMap.attribution(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (p.rating != null) ...[
            OutlinedPill(
              radius: 24,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StarRating(value: p.rating!.stars.toDouble()),
                      const SizedBox(width: 8),
                      Text('Calificación del servicio', style: AppText.arvo(size: 13)),
                    ],
                  ),
                  if (p.rating!.raterName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Calificó: ${p.rating!.raterName}',
                        style: AppText.arvo(size: 12, color: AppColors.navInactive),
                      ),
                    ),
                  if (p.rating!.comment.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('"${p.rating!.comment}"', style: AppText.arvo(size: 13)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          ..._actions(p),
          const SizedBox(height: 8),
          Text('Historial', style: AppText.arvo(size: 16, weight: FontWeight.w700)),
          const SizedBox(height: 12),
          HistoryTimeline(entries: p.history),
        ],
      ),
    );
  }

  Widget _header(Pickup p) {
    final materials = p.materials.map((m) => WasteCategory.fromKey(m).label).join(', ');
    return OutlinedPill(
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping_rounded, color: AppColors.accent, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Recolección', style: AppText.arvo(size: 20, weight: FontWeight.w700)),
              ),
              StatusChip(status: p.status),
            ],
          ),
          const SizedBox(height: 10),
          _line(Icons.place_outlined, '${p.address} (${p.zone})'),
          _line(Icons.recycling, materials),
          if (p.scheduledFor != null) _line(Icons.event_rounded, 'Fecha: ${formatDate(p.scheduledFor)}'),
          if (p.notes.isNotEmpty) _line(Icons.notes_rounded, p.notes),
          if (p.requesterName != null) _line(Icons.person_outline_rounded, 'Solicitó: ${p.requesterName}'),
          if (p.assigneeName != null) _line(Icons.engineering_outlined, 'Atiende: ${p.assigneeName}'),
          _line(Icons.schedule_rounded, 'Solicitada ${timeAgo(p.createdAt)}'),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.navInactive),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AppText.arvo(size: 13, height: 1.3))),
        ],
      ),
    );
  }

  Widget _full(Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SizedBox(width: double.infinity, child: child),
      );

  List<Widget> _actions(Pickup p) {
    final me = _me;
    if (me == null) return const [];
    final out = <Widget>[];
    final isOwner = p.userId == me.id;
    final open = p.status == 'solicitada' || p.status == 'programada';

    if (isOwner && me.role == 'vecino') {
      if (p.status == 'completada' && p.rating == null) {
        out.add(_full(PrimaryButton(
          label: 'Calificar el servicio',
          icon: Icons.star_rounded,
          loading: _busy,
          onPressed: () => _review(p),
        )));
      }
      if (open) {
        out.add(_full(SecondaryButton(
          label: 'Cancelar solicitud',
          icon: Icons.cancel_outlined,
          onPressed: _busy ? null : () => _cancel(p),
        )));
      }
    }

    if (me.role == 'operador') {
      if (p.status == 'solicitada') {
        out.add(_full(PrimaryButton(
          label: 'Programar recolección',
          icon: Icons.event_available_rounded,
          loading: _busy,
          onPressed: () => _claim(p),
        )));
      }
      if (p.status == 'programada' && p.assigneeId == me.id) {
        out.add(_full(PrimaryButton(
          label: 'Marcar como realizada',
          icon: Icons.task_alt_rounded,
          loading: _busy,
          onPressed: () => _complete(p),
        )));
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Necesitas una foto y estar a menos de 100 m de la dirección.',
            style: AppText.arvo(size: 12, color: AppColors.navInactive),
          ),
        ));
        out.add(_full(SecondaryButton(
          label: 'Devolver a la cola',
          icon: Icons.undo_rounded,
          onPressed: _busy
              ? null
              : () => _run(() => _api.releasePickup(p.id), success: 'La solicitud volvió a la cola.'),
        )));
      }
    }

    if (me.role == 'admin' && open) {
      out.add(_full(PrimaryButton(
        label: p.status == 'programada' ? 'Reasignar a otro operador' : 'Asignar a un operador',
        icon: Icons.assignment_ind_rounded,
        loading: _busy,
        onPressed: () => _assign(p),
      )));
      if (p.status == 'programada') {
        out.add(_full(SecondaryButton(
          label: 'Devolver a la cola',
          icon: Icons.undo_rounded,
          onPressed: _busy
              ? null
              : () => _run(() => _api.releasePickup(p.id), success: 'La solicitud volvió a la cola.'),
        )));
      }
    }
    return out;
  }
}
