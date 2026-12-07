/// Reciclador. Se postula ("pendiente") y el personal municipal lo verifica.
class Recycler {
  const Recycler({
    required this.id,
    required this.name,
    required this.phone,
    required this.materials,
    required this.zone,
    required this.status,
    this.experience = '',
    this.ci,
    this.ratingAverage,
    this.ratingCount = 0,
    this.myStars,
  });

  final String id;
  final String name;
  final String phone;
  final List<String> materials;
  final String zone;

  /// 'pendiente' | 'aprobado' | 'rechazado'
  final String status;

  /// Experiencia declarada por el reciclador (visible para todos).
  final String experience;

  /// Carnet de identidad. Dato privado: solo llega cuando lo pide el personal
  /// municipal (en el directorio público es `null`).
  final String? ci;

  /// Promedio de estrellas que le pusieron los vecinos (null si nadie calificó).
  final double? ratingAverage;

  /// Cuántos vecinos lo calificaron.
  final int ratingCount;

  /// La calificación que le puso el vecino actual (null si no calificó aún).
  final int? myStars;

  factory Recycler.fromJson(Map<String, dynamic> json) {
    return Recycler(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      materials: ((json['materials'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(),
      zone: (json['zone'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'aprobado',
      experience: (json['experience'] as String?) ?? '',
      ci: json['ci'] as String?,
      ratingAverage: (json['ratingAverage'] as num?)?.toDouble(),
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      myStars: (json['myStars'] as num?)?.toInt(),
    );
  }
}
