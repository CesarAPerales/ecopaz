/// Calificación (1 a 5 estrellas) de un servicio.
class RatingInfo {
  const RatingInfo({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.stars,
    required this.createdAt,
    this.tags = const [],
    this.comment = '',
    this.appealText,
    this.reviewed = false,
    this.adminNote = '',
    this.raterName,
    this.operatorName,
  });

  final String id;
  final String entityType;
  final String entityId;
  final int stars;
  final DateTime createdAt;
  final List<String> tags;
  final String comment;

  /// Respuesta del operador cuando considera injusta la calificación.
  final String? appealText;
  final bool reviewed;
  final String adminNote;

  /// Solo los administradores ven quién calificó.
  final String? raterName;
  final String? operatorName;

  factory RatingInfo.fromJson(Map<String, dynamic> json) {
    final appeal = json['appeal'];
    return RatingInfo(
      id: (json['id'] as String?) ?? '',
      entityType: (json['entityType'] as String?) ?? 'report',
      entityId: (json['entityId'] as String?) ?? '',
      stars: (json['stars'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      tags: ((json['tags'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(),
      comment: (json['comment'] as String?) ?? '',
      appealText: appeal is Map ? appeal['text'] as String? : null,
      reviewed: (json['reviewed'] as bool?) ?? false,
      adminNote: (json['adminNote'] as String?) ?? '',
      raterName: json['raterName'] as String?,
      operatorName: json['operatorName'] as String?,
    );
  }
}

/// Resumen de calificaciones: promedio, cantidad y distribución.
class RatingSummary {
  const RatingSummary({
    required this.count,
    required this.average,
    required this.distribution,
    required this.tags,
  });

  final int count;
  final double? average;
  final Map<int, int> distribution;
  final Map<String, int> tags;

  factory RatingSummary.fromJson(Map<String, dynamic> json) {
    final dist = <int, int>{};
    ((json['distribution'] as Map<String, dynamic>?) ?? const {}).forEach((k, v) {
      final key = int.tryParse(k);
      if (key != null) dist[key] = (v as num).toInt();
    });
    final tags = <String, int>{};
    ((json['tags'] as Map<String, dynamic>?) ?? const {}).forEach((k, v) {
      tags[k] = (v as num).toInt();
    });
    return RatingSummary(
      count: (json['count'] as num?)?.toInt() ?? 0,
      average: (json['average'] as num?)?.toDouble(),
      distribution: dist,
      tags: tags,
    );
  }
}
