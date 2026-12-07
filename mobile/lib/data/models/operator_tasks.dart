import 'pickup.dart';
import 'report.dart';
import 'rating_info.dart';

/// Tareas de un operador: las suyas y las disponibles en sus zonas.
class OperatorTasks {
  const OperatorTasks({
    required this.zones,
    required this.reportsMine,
    required this.reportsAvailable,
    required this.pickupsMine,
    required this.pickupsAvailable,
  });

  final List<String> zones;
  final List<Report> reportsMine;
  final List<Report> reportsAvailable;
  final List<Pickup> pickupsMine;
  final List<Pickup> pickupsAvailable;

  int get mineCount => reportsMine.length + pickupsMine.length;
  int get availableCount => reportsAvailable.length + pickupsAvailable.length;

  static List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) parse) {
    return ((raw as List<dynamic>?) ?? const [])
        .map((e) => parse(e as Map<String, dynamic>))
        .toList();
  }

  factory OperatorTasks.fromJson(Map<String, dynamic> json) {
    final reports = (json['reports'] as Map<String, dynamic>?) ?? const {};
    final pickups = (json['pickups'] as Map<String, dynamic>?) ?? const {};
    return OperatorTasks(
      zones: ((json['zones'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(),
      reportsMine: _list(reports['mine'], Report.fromJson),
      reportsAvailable: _list(reports['available'], Report.fromJson),
      pickupsMine: _list(pickups['mine'], Pickup.fromJson),
      pickupsAvailable: _list(pickups['available'], Pickup.fromJson),
    );
  }
}

/// Métricas de desempeño de un operador.
class OperatorStats {
  const OperatorStats({
    required this.operatorId,
    required this.name,
    required this.zones,
    required this.active,
    required this.resolved,
    required this.resolvedLast24h,
    required this.reopened,
    required this.reopenRate,
    required this.avgResolutionHours,
    required this.activeTasks,
    required this.rating,
    this.recent = const [],
  });

  final String operatorId;
  final String name;
  final List<String> zones;
  final bool active;
  final int resolved;
  final int resolvedLast24h;
  final int reopened;
  final int reopenRate;
  final double? avgResolutionHours;
  final int activeTasks;
  final RatingSummary rating;

  /// Últimas calificaciones (solo en "mi desempeño").
  final List<RatingInfo> recent;

  factory OperatorStats.fromJson(Map<String, dynamic> json) {
    return OperatorStats(
      operatorId: (json['operatorId'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      zones: ((json['zones'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(),
      active: (json['active'] as bool?) ?? true,
      resolved: (json['resolved'] as num?)?.toInt() ?? 0,
      resolvedLast24h: (json['resolvedLast24h'] as num?)?.toInt() ?? 0,
      reopened: (json['reopened'] as num?)?.toInt() ?? 0,
      reopenRate: (json['reopenRate'] as num?)?.toInt() ?? 0,
      avgResolutionHours: (json['avgResolutionHours'] as num?)?.toDouble(),
      activeTasks: (json['activeTasks'] as num?)?.toInt() ?? 0,
      rating: RatingSummary.fromJson((json['rating'] as Map<String, dynamic>?) ?? const {}),
      recent: ((json['recent'] as List<dynamic>?) ?? const [])
          .map((e) => RatingInfo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
