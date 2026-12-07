/// Estadística de reportes por macrodistrito.
class ZoneStat {
  const ZoneStat({
    required this.zone,
    required this.lat,
    required this.lng,
    required this.total,
    required this.pending,
    required this.inProgress,
    required this.resolved,
    required this.severity,
  });

  final String zone;
  final double lat;
  final double lng;
  final int total;
  final int pending;
  final int inProgress;
  final int resolved;

  /// 'alta' | 'media' | 'baja'
  final String severity;

  factory ZoneStat.fromJson(Map<String, dynamic> json) {
    final center = json['center'] as Map<String, dynamic>;
    return ZoneStat(
      zone: json['zone'] as String,
      lat: (center['lat'] as num).toDouble(),
      lng: (center['lng'] as num).toDouble(),
      total: (json['total'] as num).toInt(),
      pending: (json['pending'] as num).toInt(),
      inProgress: (json['inProgress'] as num).toInt(),
      resolved: (json['resolved'] as num).toInt(),
      severity: (json['severity'] as String?) ?? 'baja',
    );
  }
}
