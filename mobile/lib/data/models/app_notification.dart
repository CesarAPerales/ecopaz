class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    this.refType,
    this.refId,
  });

  final String id;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;

  /// Si no es nulo, al tocar la notificación se abre ese reporte o recolección.
  final String? refType;
  final String? refId;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      title: json['title'] as String,
      body: (json['body'] as String?) ?? '',
      read: (json['read'] as bool?) ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      refType: json['refType'] as String?,
      refId: json['refId'] as String?,
    );
  }

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      read: read ?? this.read,
      createdAt: createdAt,
      refType: refType,
      refId: refId,
    );
  }
}
