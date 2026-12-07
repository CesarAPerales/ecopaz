import '../../core/constants/app_config.dart';
import 'history_entry.dart';
import 'rating_info.dart';

/// Solicitud de recolección.
class Pickup {
  const Pickup({
    required this.id,
    required this.address,
    required this.lat,
    required this.lng,
    required this.zone,
    required this.materials,
    required this.status,
    required this.createdAt,
    this.notes = '',
    this.userId = '',
    this.assigneeId,
    this.assigneeName,
    this.requesterName,
    this.scheduledFor,
    this.evidencePhotoUrl,
    this.rating,
    this.history = const [],
  });

  final String id;
  final String address;
  final double lat;
  final double lng;
  final String zone;
  final List<String> materials;
  final String status;
  final DateTime createdAt;
  final String notes;
  final String userId;
  final String? assigneeId;
  final String? assigneeName;
  final String? requesterName;

  /// Fecha AAAA-MM-DD.
  final String? scheduledFor;
  final String? evidencePhotoUrl;
  final RatingInfo? rating;
  final List<HistoryEntry> history;

  String? get evidenceFullUrl =>
      evidencePhotoUrl == null ? null : '${AppConfig.apiBaseUrl}$evidencePhotoUrl';

  factory Pickup.fromJson(Map<String, dynamic> json) {
    final rating = json['rating'];
    return Pickup(
      id: json['id'] as String,
      address: (json['address'] as String?) ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      zone: (json['zone'] as String?) ?? '',
      materials: ((json['materials'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(),
      status: (json['status'] as String?) ?? 'solicitada',
      createdAt: DateTime.parse(json['createdAt'] as String),
      notes: (json['notes'] as String?) ?? '',
      userId: (json['userId'] as String?) ?? '',
      assigneeId: json['assigneeId'] as String?,
      assigneeName: json['assigneeName'] as String?,
      requesterName: json['requesterName'] as String?,
      scheduledFor: json['scheduledFor'] as String?,
      evidencePhotoUrl: json['evidencePhotoUrl'] as String?,
      rating: rating is Map<String, dynamic> ? RatingInfo.fromJson(rating) : null,
      history: ((json['history'] as List<dynamic>?) ?? const [])
          .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
