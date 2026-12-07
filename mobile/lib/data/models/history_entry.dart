/// Una línea del historial de un reporte o recolección.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.action,
    required this.actorName,
    required this.actorRole,
    required this.createdAt,
    this.from,
    this.to,
    this.note = '',
  });

  final String id;
  final String action;
  final String actorName;
  final String actorRole;
  final DateTime createdAt;
  final String? from;
  final String? to;
  final String note;

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      id: (json['id'] as String?) ?? '',
      action: (json['action'] as String?) ?? '',
      actorName: (json['actorName'] as String?) ?? 'Sistema',
      actorRole: (json['actorRole'] as String?) ?? 'sistema',
      createdAt: DateTime.parse(json['createdAt'] as String),
      from: json['from'] as String?,
      to: json['to'] as String?,
      note: (json['note'] as String?) ?? '',
    );
  }
}
