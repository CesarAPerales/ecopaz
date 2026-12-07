/// Usuario de la app. Roles: `vecino`, `operador`, `admin`.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.zone = '',
    this.active = true,
    this.reports = 0,
    this.invalidReports = 0,
    this.zones = const [],
    this.operatorStatus,
    this.experience = '',
    this.requestedZones = const [],
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String phone;
  final String zone;
  final bool active;

  /// Solo vienen en el listado de administración.
  final int reports;
  final int invalidReports;

  /// Zonas que atiende un operador.
  final List<String> zones;

  /// Datos de la solicitud para ser operador (solo cuando aplica).
  /// `operatorStatus`: 'pending' | 'approved' | 'rejected' | null.
  final String? operatorStatus;
  final String experience;
  final List<String> requestedZones;

  /// La cuenta tiene una solicitud de trabajador pendiente.
  bool get hasPendingOperatorRequest => operatorStatus == 'pending';

  bool get isAdmin => role == 'admin';

  /// Operadores y administradores (personal municipal).
  bool get isStaff => role == 'admin' || role == 'operador';

  String get roleLabel => roleName(role);

  static String roleName(String role) {
    switch (role) {
      case 'admin':
        return 'Administrador';
      case 'operador':
        return 'Operador';
      default:
        return 'Vecino';
    }
  }

  static const List<String> allRoles = ['vecino', 'operador', 'admin'];

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'vecino',
      phone: (json['phone'] as String?) ?? '',
      zone: (json['zone'] as String?) ?? '',
      active: (json['active'] as bool?) ?? true,
      reports: (json['reports'] as num?)?.toInt() ?? 0,
      invalidReports: (json['invalidReports'] as num?)?.toInt() ?? 0,
      zones: ((json['zones'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(),
      operatorStatus: (json['operatorApp'] as Map<String, dynamic>?)?['status'] as String?,
      experience: (json['experience'] as String?) ?? '',
      requestedZones:
          ((json['requestedZones'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(),
    );
  }
}
