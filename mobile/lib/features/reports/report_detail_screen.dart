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
import '../../core/widgets/reason_dialog.dart';
import '../../core/widgets/stars.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/auth_user.dart';
import '../../data/models/rating_info.dart';
import '../../data/models/report.dart';
import '../../data/services/api_client.dart';
import '../../data/services/auth_session.dart';
import '../../data/services/ecopaz_api.dart';
import '../../data/services/location_service.dart';
import '../map/la_paz_map.dart';
import '../map/map_markers.dart';
import '../staff/operator_picker.dart';
import 'review_sheet.dart';

/// Detalle de un reporte. Las acciones disponibles dependen de tu rol y del
/// estado: el vecino confirma y califica, el operador atiende, el admin asigna.
class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final EcoPazApi _api = EcoPazApi.instance;

  Report? _report;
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
      final r = await _api.reportDetail(widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = r;
        _error = null;
        _mapOptions ??= LaPazMap.miniOptions(LatLng(r.lat, r.lng));
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_report == null) setState(() => _error = e.toString());
    }
  }

  /// Ejecuta una acción del servidor y actualiza la pantalla con el resultado.
  Future<void> _run(Future<Report> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() => _report = updated);
      if (success != null) showAppSnack(context, success);
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<PickedPhoto?> _pickPhoto() async {
    try {
      return await PhotoHelper.pick(context);
    } on PhotoException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
      return null;
    }
  }

  Future<({double lat, double lng})?> _position() async {
    try {
      final p = await LocationService.current();
      return (lat: p.latitude, lng: p.longitude);
    } on LocationException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
      return null;
    }
  }

  // ------------------------------------------------------------ Acciones
  Future<void> _resolve(Report r) async {
    final photo = await _pickPhoto();
    if (photo == null || !mounted) return;
    final dataUri = photo.dataUri;
    setState(() => _busy = true);
    final pos = await _position(); // el backend comprueba que estés cerca
    if (!mounted) return;
    setState(() => _busy = false);
    if (pos == null) return;
    await _run(
      () => _api.resolveReport(r.id, lat: pos.lat, lng: pos.lng, photoBase64: dataUri),
      success: 'Marcado como resuelto. Ahora el vecino debe confirmarlo.',
    );
  }

  Future<void> _unresolvable(Report r) async {
    final reason = await askReason(
      context,
      title: '¿Por qué no pudiste resolverlo?',
      hint: 'Ej: no hay acceso, el lugar ya estaba limpio',
    );
    if (reason == null) return;
    await _run(() => _api.unresolvableReport(r.id, reason), success: 'Se avisó al administrador.');
  }

  Future<void> _invalid(Report r) async {
    final reason = await askReason(
      context,
      title: 'Marcar como inválido',
      hint: 'Ej: reporte falso, terreno limpio, duplicado',
    );
    if (reason == null) return;
    await _run(() => _api.invalidReport(r.id, reason), success: 'Reporte marcado como inválido.');
  }

  Future<void> _assign(Report r) async {
    final op = await pickOperator(context, excludeUserId: r.userId);
    if (op == null) return;
    await _run(() => _api.assignReport(r.id, op.id), success: 'Asignado a ${op.name}.');
  }

  Future<void> _review(Report r) async {
    final res = await showReviewSheet(
      context,
      title: 'Confirma y califica',
      askResolved: true,
    );
    if (res == null) return;
    final resolved = res.resolved ?? true;
    await _run(
      () => _api.reviewReport(
        r.id,
        resolved: resolved,
        stars: res.stars,
        tags: res.tags,
        comment: res.comment,
      ),
      success: resolved
          ? '¡Gracias! El reporte quedó cerrado.'
          : 'Gracias. Reabrimos el reporte para que vuelvan a atenderlo.',
    );
  }

  Future<void> _appeal(RatingInfo rating) async {
    final text = await askReason(
      context,
      title: 'Explica tu versión',
      hint: 'Ej: el vecino no estaba, el lugar era inaccesible',
      confirmLabel: 'Enviar',
    );
    if (text == null) return;
    try {
      await _api.appealRating(rating.id, text);
      if (mounted) showAppSnack(context, 'Tu respuesta fue enviada al administrador.');
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    }
  }

  Future<void> _toggleReviewed(RatingInfo rating) async {
    try {
      await _api.reviewRating(rating.id, reviewed: !rating.reviewed);
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    }
  }

  // ---------------------------------------------------------------- Vista
  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Detalle del reporte', child: _body());
  }

  Widget _body() {
    final r = _report;
    if (r == null) {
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

    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          _header(r),
          const SizedBox(height: 16),
          if (r.photoFullUrl != null) ...[
            _photo('Foto del reporte', r.photoFullUrl!),
            const SizedBox(height: 16),
          ],
          if (r.evidenceFullUrl != null) ...[
            _photo('Así quedó (foto del operador)', r.evidenceFullUrl!),
            const SizedBox(height: 16),
          ],
          _miniMap(r),
          const SizedBox(height: 16),
          if (r.rating != null) ...[
            _ratingCard(r),
            const SizedBox(height: 16),
          ],
          ..._actions(r),
          const SizedBox(height: 8),
          Text('Historial', style: AppText.arvo(size: 16, weight: FontWeight.w700)),
          const SizedBox(height: 12),
          HistoryTimeline(entries: r.history),
        ],
      ),
    );
  }

  Widget _header(Report r) {
    final category = WasteCategory.fromKey(r.category);
    final lines = <Widget>[
      Text(
        '${r.zone} · ${timeAgo(r.createdAt)}',
        style: AppText.arvo(size: 13, color: AppColors.navInactive),
      ),
      if (r.address.isNotEmpty) _line(Icons.place_outlined, r.address),
      if (r.description.isNotEmpty) _line(Icons.notes_rounded, r.description),
      if (r.supportCount > 0)
        _line(Icons.groups_rounded, '${r.supportCount} vecinos más apoyan este reporte'),
      if (r.reporterName != null) _line(Icons.person_outline_rounded, 'Reportó: ${r.reporterName}'),
      if (r.assigneeName != null) _line(Icons.engineering_outlined, 'Atiende: ${r.assigneeName}'),
      if (r.reopenedCount > 0)
        _line(Icons.replay_rounded, 'Reabierto ${r.reopenedCount} ${r.reopenedCount == 1 ? 'vez' : 'veces'}'),
      if (r.status == 'invalido' && r.invalidReason != null)
        _line(Icons.block_rounded, 'Motivo: ${r.invalidReason}'),
      if (r.status == 'no_resuelto' && r.unresolvedReason != null)
        _line(Icons.report_problem_outlined, 'Motivo: ${r.unresolvedReason}'),
      if (r.autoClosed) _line(Icons.timer_outlined, 'Se cerró automáticamente sin respuesta del vecino'),
    ];

    return OutlinedPill(
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(category.icon, color: AppColors.accent, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(category.label, style: AppText.arvo(size: 20, weight: FontWeight.w700)),
              ),
              StatusChip(status: r.status),
            ],
          ),
          const SizedBox(height: 10),
          ...lines,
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

  Widget _photo(String title, String url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.arvo(size: 14, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.network(
            url,
            height: 190,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 80,
              alignment: Alignment.center,
              color: Colors.black26,
              child: Text('No se pudo cargar la foto', style: AppText.arvo(size: 12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniMap(Report r) {
    final options = _mapOptions;
    if (options == null) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 160,
        child: FlutterMap(
          options: options,
          children: [
            LaPazMap.tileLayer(),
            MarkerLayer(markers: [pinMarker(LatLng(r.lat, r.lng), const Color(0xFFE53935))]),
            LaPazMap.attribution(),
          ],
        ),
      ),
    );
  }

  Widget _ratingCard(Report r) {
    final rating = r.rating!;
    final me = _me;
    final canAppeal = me != null &&
        me.role == 'operador' &&
        me.id == r.resolvedBy &&
        rating.appealText == null;

    return OutlinedPill(
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StarRating(value: rating.stars.toDouble()),
              const SizedBox(width: 8),
              Text('Calificación del servicio', style: AppText.arvo(size: 13)),
            ],
          ),
          if (rating.raterName != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Calificó: ${rating.raterName}',
                style: AppText.arvo(size: 12, color: AppColors.navInactive),
              ),
            ),
          if (rating.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in rating.tags)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white54),
                      ),
                      child: Text(ratingTagLabels[t] ?? t, style: AppText.arvo(size: 11)),
                    ),
                ],
              ),
            ),
          if (rating.comment.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('"${rating.comment}"', style: AppText.arvo(size: 13, height: 1.3)),
            ),
          if (rating.appealText != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Respuesta del operador: ${rating.appealText}',
                style: AppText.arvo(size: 12, color: AppColors.warning, height: 1.3),
              ),
            ),
          if (canAppeal)
            TextButton.icon(
              onPressed: () => _appeal(rating),
              icon: const Icon(Icons.reply_rounded, size: 18),
              label: Text('Explicar mi versión', style: AppText.arvo(size: 13, color: AppColors.accent)),
            ),
          if (me != null && me.role == 'admin')
            Row(
              children: [
                Expanded(
                  child: Text(
                    rating.reviewed ? 'Revisada por el administrador' : 'Pendiente de revisión',
                    style: AppText.arvo(size: 12, color: AppColors.navInactive),
                  ),
                ),
                Switch(
                  value: rating.reviewed,
                  activeThumbColor: AppColors.progressGreen,
                  onChanged: (_) => _toggleReviewed(rating),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _full(Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SizedBox(width: double.infinity, child: child),
      );

  Widget _secondary(String label, IconData icon, VoidCallback onTap) {
    return _full(SecondaryButton(label: label, icon: icon, onPressed: _busy ? null : onTap));
  }

  List<Widget> _actions(Report r) {
    final me = _me;
    if (me == null) return const [];
    final out = <Widget>[];
    final isOwner = r.userId == me.id;
    final inQueue = r.status == 'pendiente' || r.status == 'reabierto';
    final inAttention = r.status == 'asignado' || r.status == 'en_camino';
    final mine = r.assigneeId == me.id;

    // Quien reportó confirma y califica (si no fue quien hizo el trabajo).
    if (isOwner && r.status == 'por_confirmar' && r.resolvedBy != me.id) {
      out.add(_infoBox('El operador indica que ya resolvió el problema. Confirma si es cierto y califica el servicio.'));
      out.add(_full(PrimaryButton(
        label: 'Confirmar y calificar',
        icon: Icons.verified_rounded,
        loading: _busy,
        onPressed: () => _review(r),
      )));
    }

    if (me.role == 'operador') {
      if (inQueue && !isOwner) {
        out.add(_full(PrimaryButton(
          label: 'Tomar este reporte',
          icon: Icons.front_hand_rounded,
          loading: _busy,
          onPressed: () => _run(() => _api.claimReport(r.id), success: 'Reporte tomado. ¡Es tuyo!'),
        )));
      }
      if (mine && r.status == 'asignado') {
        out.add(_full(PrimaryButton(
          label: 'Voy en camino',
          icon: Icons.directions_walk_rounded,
          loading: _busy,
          onPressed: () => _run(() => _api.startReport(r.id), success: 'Se avisó al vecino que vas en camino.'),
        )));
      }
      if (mine && inAttention) {
        out.add(_full(PrimaryButton(
          label: 'Marcar como resuelto',
          icon: Icons.task_alt_rounded,
          loading: _busy,
          onPressed: () => _resolve(r),
        )));
        out.add(_infoBox('Necesitas una foto de cómo quedó el lugar y estar a menos de 100 m del reporte.'));
        out.add(_secondary('No pude resolverlo', Icons.report_problem_outlined, () => _unresolvable(r)));
        out.add(_secondary('Es un reporte inválido', Icons.block_rounded, () => _invalid(r)));
        out.add(_secondary('Devolver a la cola', Icons.undo_rounded, () {
          _run(() => _api.releaseReport(r.id), success: 'El reporte volvió a la cola.');
        }));
      }
    }

    if (me.role == 'admin') {
      final assignable = inQueue || inAttention || r.status == 'no_resuelto';
      if (assignable) {
        out.add(_full(PrimaryButton(
          label: inAttention ? 'Reasignar a otro operador' : 'Asignar a un operador',
          icon: Icons.assignment_ind_rounded,
          loading: _busy,
          onPressed: () => _assign(r),
        )));
        out.add(_secondary('Marcar como inválido', Icons.block_rounded, () => _invalid(r)));
      }
      if (inAttention) {
        out.add(_secondary('Devolver a la cola', Icons.undo_rounded, () {
          _run(() => _api.releaseReport(r.id), success: 'El reporte volvió a la cola.');
        }));
      }
    }
    return out;
  }

  Widget _infoBox(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: AppText.arvo(size: 12, color: AppColors.navInactive, height: 1.3)),
    );
  }
}
