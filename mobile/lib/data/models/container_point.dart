/// Contenedor / punto de reciclaje.
class ContainerPoint {
  const ContainerPoint({
    required this.id,
    required this.name,
    required this.address,
    required this.types,
    required this.lat,
    required this.lng,
    this.distanceMeters,
  });

  final String id;
  final String name;
  final String address;
  final List<String> types;
  final double lat;
  final double lng;

  /// Solo viene cuando se consulta con la ubicación del usuario.
  final double? distanceMeters;

  factory ContainerPoint.fromJson(Map<String, dynamic> json) {
    final rawTypes = (json['types'] as List<dynamic>?) ?? const [];
    return ContainerPoint(
      id: json['id'] as String,
      name: json['name'] as String,
      address: (json['address'] as String?) ?? '',
      types: rawTypes.map((e) => e.toString()).toList(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
    );
  }
}
