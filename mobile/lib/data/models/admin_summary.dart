import 'rating_info.dart';

/// Resumen del panel de administración.
class AdminSummary {
  const AdminSummary({
    required this.usersTotal,
    required this.vecinos,
    required this.operadores,
    required this.admins,
    required this.reportsTotal,
    required this.reportsByStatus,
    required this.needsAttention,
    required this.autoClosed,
    required this.pickupsTotal,
    required this.pickupsByStatus,
    required this.pendingRecyclers,
    required this.pendingOperators,
    required this.avgResolutionHours,
    required this.rating,
    required this.unreviewedLowRatings,
  });

  final int usersTotal;
  final int vecinos;
  final int operadores;
  final int admins;
  final int reportsTotal;
  final Map<String, int> reportsByStatus;
  final int needsAttention;
  final int autoClosed;
  final int pickupsTotal;
  final Map<String, int> pickupsByStatus;
  final int pendingRecyclers;
  final int pendingOperators;
  final double? avgResolutionHours;
  final RatingSummary rating;
  final int unreviewedLowRatings;

  static Map<String, int> _counts(dynamic raw) {
    final out = <String, int>{};
    ((raw as Map<String, dynamic>?) ?? const {}).forEach((k, v) {
      out[k] = (v as num).toInt();
    });
    return out;
  }

  factory AdminSummary.fromJson(Map<String, dynamic> json) {
    final users = (json['users'] as Map<String, dynamic>?) ?? const {};
    final reports = (json['reports'] as Map<String, dynamic>?) ?? const {};
    final pickups = (json['pickups'] as Map<String, dynamic>?) ?? const {};
    return AdminSummary(
      usersTotal: (users['total'] as num?)?.toInt() ?? 0,
      vecinos: (users['vecinos'] as num?)?.toInt() ?? 0,
      operadores: (users['operadores'] as num?)?.toInt() ?? 0,
      admins: (users['admins'] as num?)?.toInt() ?? 0,
      reportsTotal: (reports['total'] as num?)?.toInt() ?? 0,
      reportsByStatus: _counts(reports['byStatus']),
      needsAttention: (reports['needsAttention'] as num?)?.toInt() ?? 0,
      autoClosed: (reports['autoClosed'] as num?)?.toInt() ?? 0,
      pickupsTotal: (pickups['total'] as num?)?.toInt() ?? 0,
      pickupsByStatus: _counts(pickups['byStatus']),
      pendingRecyclers: (json['pendingRecyclers'] as num?)?.toInt() ?? 0,
      pendingOperators: (json['pendingOperators'] as num?)?.toInt() ?? 0,
      avgResolutionHours: (json['avgResolutionHours'] as num?)?.toDouble(),
      rating: RatingSummary.fromJson((json['rating'] as Map<String, dynamic>?) ?? const {}),
      unreviewedLowRatings: (json['unreviewedLowRatings'] as num?)?.toInt() ?? 0,
    );
  }
}
