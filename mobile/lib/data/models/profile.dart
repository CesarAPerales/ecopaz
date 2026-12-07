class Profile {
  const Profile({
    required this.name,
    required this.email,
    required this.phone,
    required this.zone,
    required this.role,
    required this.reports,
    required this.pickups,
    required this.recyclers,
  });

  final String name;
  final String email;
  final String phone;
  final String zone;
  final String role;
  final int reports;
  final int pickups;
  final int recyclers;

  factory Profile.fromJson(Map<String, dynamic> json) {
    final stats = (json['stats'] as Map<String, dynamic>?) ?? const {};
    return Profile(
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      zone: (json['zone'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'vecino',
      reports: (stats['reports'] as num?)?.toInt() ?? 0,
      pickups: (stats['pickups'] as num?)?.toInt() ?? 0,
      recyclers: (stats['recyclers'] as num?)?.toInt() ?? 0,
    );
  }
}
