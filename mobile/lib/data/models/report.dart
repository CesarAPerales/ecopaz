import '../../core/constants/app_config.dart';
import 'history_entry.dart';
import 'rating_info.dart';

List<HistoryEntry> _parseHistory(dynamic raw) {
  return ((raw as List<dynamic>?) ?? const [])
      .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
      .toList();
}

class Report {
  const Report({
    required this.id,
    required this.category,
    required this.description,
    required this.lat,
    required this.lng,
    required this.address,
    required this.zone,
    required this.status,
    required this.createdAt,
    this.photoUrl,
    this.userId = '',
    this.assigneeId,
    this.assigneeName,
    this.reporterName,
    this.priority = 1,
    this.supportCount = 0,
    this.evidencePhotoUrl,
    this.reopenedCount = 0,
    this.invalidReason,
    this.unresolvedReason,
    this.resolvedBy,
    this.autoClosed = false,
    this.rating,
    this.history = const [],
  });

  final String id;
  final String category;
  final String description;
  final double lat;
  final double lng;
  final String address;
  final String zone;
  final String status;
  final DateTime createdAt;
  final String? photoUrl;
  final String userId;
  final String? assigneeId;
  final String? assigneeName;

  /// Solo el personal ve quién reportó.
  final String? reporterName;
  final int priority;
  final int supportCount;
  final String? evidencePhotoUrl;
  final int reopenedCount;
  final String? invalidReason;
  final String? unresolvedReason;
  final String? resolvedBy;
  final bool autoClosed;
  final RatingInfo? rating;
  final List<HistoryEntry> history;

  static String? _full(String? path) =>
      path == null ? null : '${AppConfig.apiBaseUrl}$path';

  /// URL absoluta de la foto (el backend devuelve una ruta relativa).
  String? get photoFullUrl => _full(photoUrl);

  /// Foto con la que el operador demostró que limpió el lugar.
  String? get evidenceFullUrl => _full(evidencePhotoUrl);

  factory Report.fromJson(Map<String, dynamic> json) {
    final rating = json['rating'];
    return Report(
      id: json['id'] as String,
      category: (json['category'] as String?) ?? 'otros',
      description: (json['description'] as String?) ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      address: (json['address'] as String?) ?? '',
      zone: (json['zone'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'pendiente',
      createdAt: DateTime.parse(json['createdAt'] as String),
      photoUrl: json['photoUrl'] as String?,
      userId: (json['userId'] as String?) ?? '',
      assigneeId: json['assigneeId'] as String?,
      assigneeName: json['assigneeName'] as String?,
      reporterName: json['reporterName'] as String?,
      priority: (json['priority'] as num?)?.toInt() ?? 1,
      supportCount: (json['supportCount'] as num?)?.toInt() ?? 0,
      evidencePhotoUrl: json['evidencePhotoUrl'] as String?,
      reopenedCount: (json['reopenedCount'] as num?)?.toInt() ?? 0,
      invalidReason: json['invalidReason'] as String?,
      unresolvedReason: json['unresolvedReason'] as String?,
      resolvedBy: json['resolvedBy'] as String?,
      autoClosed: (json['autoClosed'] as bool?) ?? false,
      rating: rating is Map<String, dynamic> ? RatingInfo.fromJson(rating) : null,
      history: _parseHistory(json['history']),
    );
  }
}
