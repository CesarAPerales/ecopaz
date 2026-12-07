import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/app_notification.dart';
import '../../data/services/ecopaz_api.dart';
import '../pickup/pickup_detail_screen.dart';
import '../reports/report_detail_screen.dart';

/// Notificaciones (mockup 4): lista de tarjetas redondeadas.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.active,
    required this.onUnreadChanged,
  });

  /// `true` cuando esta pestaña está visible.
  final bool active;

  /// Informa cuántas notificaciones sin leer hay (para el contador).
  final ValueChanged<int> onUnreadChanged;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant NotificationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) _load();
  }

  int get _unread => (_items ?? const <AppNotification>[]).where((n) => !n.read).length;

  Future<void> _load() async {
    try {
      final list = await EcoPazApi.instance.notifications();
      if (!mounted) return;
      setState(() {
        _items = list;
        _error = null;
      });
      widget.onUnreadChanged(_unread);
    } on Object catch (e) {
      if (!mounted) return;
      // Si ya había datos, se conservan; solo se muestra error si no hay nada.
      if (_items == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _markRead(AppNotification n) async {
    if (n.read) return;
    final items = _items;
    if (items == null) return;
    setState(() {
      _items = [for (final i in items) i.id == n.id ? i.copyWith(read: true) : i];
    });
    widget.onUnreadChanged(_unread);
    try {
      await EcoPazApi.instance.markNotificationRead(n.id);
    } on Object {
      _load(); // revierte al estado real del servidor
    }
  }

  /// Marca como leída y, si tiene referencia, abre el reporte o la recolección.
  Future<void> _tap(AppNotification n) async {
    _markRead(n);
    final type = n.refType;
    final id = n.refId;
    if (type == null || id == null) return;
    final Widget page = type == 'pickup'
        ? PickupDetailScreen(pickupId: id)
        : ReportDetailScreen(reportId: id);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) _load();
  }

  Future<void> _markAllRead() async {
    final items = _items;
    if (items == null) return;
    setState(() {
      _items = [for (final i in items) i.copyWith(read: true)];
    });
    widget.onUnreadChanged(0);
    try {
      await EcoPazApi.instance.markAllNotificationsRead();
    } on Object {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Column(
      children: [
        ScreenHeader(
          trailing: (items != null && _unread > 0)
              ? TextButton(
                  onPressed: _markAllRead,
                  child: Text(
                    'Marcar leídas',
                    style: AppText.arvo(size: 13, color: AppColors.accent),
                  ),
                )
              : null,
        ),
        Expanded(child: _content(items)),
      ],
    );
  }

  Widget _content(List<AppNotification>? items) {
    if (items == null) {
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
    if (items.isEmpty) {
      return const EmptyView(
        message: 'No tienes notificaciones por ahora.',
        icon: Icons.notifications_none_rounded,
      );
    }
    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (_, i) => _NotificationCard(
          notification: items[i],
          onTap: () => _tap(items[i]),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.read;
    return OutlinedPill(
      radius: 32,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: AppText.arvo(
                    size: 16,
                    weight: unread ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notification.body,
                  style: AppText.arvo(
                    size: 13,
                    color: unread ? Colors.white : AppColors.navInactive,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  timeAgo(notification.createdAt),
                  style: AppText.arvo(size: 11, color: AppColors.navInactive),
                ),
              ],
            ),
          ),
          if (unread)
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.only(left: 10),
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
