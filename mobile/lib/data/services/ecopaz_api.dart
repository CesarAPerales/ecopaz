import '../models/admin_summary.dart';
import '../models/app_notification.dart';
import '../models/auth_user.dart';
import '../models/container_point.dart';
import '../models/operator_tasks.dart';
import '../models/pickup.dart';
import '../models/profile.dart';
import '../models/rating_info.dart';
import '../models/recycler.dart';
import '../models/recycling_progress.dart';
import '../models/report.dart';
import '../models/zone_stat.dart';
import 'api_client.dart';
import 'auth_session.dart';

/// Todas las llamadas al backend en un solo lugar.
class EcoPazApi {
  EcoPazApi._(this._client);

  static final EcoPazApi instance = EcoPazApi._(ApiClient());

  final ApiClient _client;

  List<Map<String, dynamic>> _list(dynamic data) {
    return (data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> _map(dynamic data) => data as Map<String, dynamic>;

  // ------------------------------------------------------------- Sesión
  Future<void> _startSession(dynamic data) async {
    final map = _map(data);
    await AuthSession.start(
      map['token'] as String,
      AuthUser.fromJson(_map(map['user'])),
    );
  }

  Future<void> login(String email, String password) async {
    final data = await _client.post('/api/auth/login', {
      'email': email,
      'password': password,
    });
    await _startSession(data);
  }

  Future<void> register(String name, String email, String password) async {
    final data = await _client.post('/api/auth/register', {
      'name': name,
      'email': email,
      'password': password,
    });
    await _startSession(data);
  }

  /// Postulación para ser operador (trabajador): crea la cuenta como vecino con
  /// una solicitud pendiente e inicia sesión. El admin la aprueba después.
  Future<void> registerOperator({
    required String name,
    required String email,
    required String password,
    required List<String> zones,
    String experience = '',
  }) async {
    final data = await _client.post('/api/auth/register-operator', {
      'name': name,
      'email': email,
      'password': password,
      'zones': zones,
      'experience': experience,
    });
    await _startSession(data);
  }

  /// Recupera la sesión guardada. Nunca lanza excepciones.
  Future<void> restoreSession() async {
    await AuthSession.loadToken();
    if (AuthSession.token == null) return;
    try {
      final data = await _client.get('/api/auth/me');
      AuthSession.user.value = AuthUser.fromJson(_map(data));
    } on Object {
      // Sin conexión o token vencido: se muestra el login.
    }
  }

  Future<void> logout() => AuthSession.end();

  // ----------------------------------------------------------- Reportes
  Future<List<Report>> reports() async {
    final data = await _client.get('/api/reports');
    return _list(data).map(Report.fromJson).toList();
  }

  Future<List<Report>> myReports() async {
    final data = await _client.get('/api/reports/mine');
    return _list(data).map(Report.fromJson).toList();
  }

  Future<Report> reportDetail(String id) async {
    final data = await _client.get('/api/reports/$id');
    return Report.fromJson(_map(data));
  }

  /// Si ya hay un reporte parecido muy cerca, el backend responde con el
  /// código `DUPLICATE` (ver [ApiException.details]). Con [confirmNew] = true
  /// se crea igualmente.
  Future<Report> createReport({
    required String category,
    required double lat,
    required double lng,
    String description = '',
    String address = '',
    String? photoBase64,
    bool confirmNew = false,
  }) async {
    final body = <String, dynamic>{
      'category': category,
      'lat': lat,
      'lng': lng,
      'description': description,
      'address': address,
    };
    if (photoBase64 != null) body['photoBase64'] = photoBase64;
    if (confirmNew) body['confirmNew'] = true;
    final data = await _client.post('/api/reports', body);
    return Report.fromJson(_map(data));
  }

  Future<Report> _reportAction(String id, String action, [Map<String, dynamic>? body]) async {
    final data = await _client.post('/api/reports/$id/$action', body ?? <String, dynamic>{});
    return Report.fromJson(_map(data));
  }

  Future<Report> supportReport(String id) => _reportAction(id, 'support');
  Future<Report> claimReport(String id) => _reportAction(id, 'claim');
  Future<Report> startReport(String id) => _reportAction(id, 'start');
  Future<Report> releaseReport(String id) => _reportAction(id, 'release');

  Future<Report> assignReport(String id, String operatorId, {String note = ''}) {
    return _reportAction(id, 'assign', {'operatorId': operatorId, 'note': note});
  }

  Future<Report> resolveReport(
    String id, {
    required double lat,
    required double lng,
    required String photoBase64,
  }) {
    return _reportAction(id, 'resolve', {
      'lat': lat,
      'lng': lng,
      'photoBase64': photoBase64,
    });
  }

  Future<Report> unresolvableReport(String id, String reason) {
    return _reportAction(id, 'unresolvable', {'reason': reason});
  }

  Future<Report> invalidReport(String id, String reason) {
    return _reportAction(id, 'invalid', {'reason': reason});
  }

  /// El vecino confirma (o no) y califica el servicio.
  Future<Report> reviewReport(
    String id, {
    required bool resolved,
    required int stars,
    List<String> tags = const [],
    String comment = '',
  }) {
    return _reportAction(id, 'review', {
      'resolved': resolved,
      'stars': stars,
      'tags': tags,
      'comment': comment,
    });
  }

  // ------------------------------------------------------- Contenedores
  Future<List<ContainerPoint>> containers() async {
    final data = await _client.get('/api/containers');
    return _list(data).map(ContainerPoint.fromJson).toList();
  }

  Future<ContainerPoint?> nearestContainer(double lat, double lng) async {
    final data = await _client.get(
      '/api/containers/nearest',
      query: {'lat': '$lat', 'lng': '$lng'},
    );
    if (data == null) return null;
    return ContainerPoint.fromJson(_map(data));
  }

  // -------------------------------------------------------------- Zonas
  Future<List<ZoneStat>> zoneAnalysis() async {
    final data = await _client.get('/api/zones/analysis');
    return _list(data).map(ZoneStat.fromJson).toList();
  }

  // -------------------------------------------------------- Recicladores
  Future<List<Recycler>> recyclers({String? status}) async {
    final data = await _client.get(
      '/api/recyclers',
      query: status == null ? null : {'status': status},
    );
    return _list(data).map(Recycler.fromJson).toList();
  }

  Future<void> createRecycler({
    required String name,
    required String phone,
    required String ci,
    required List<String> materials,
    required String zone,
    String experience = '',
  }) async {
    await _client.post('/api/recyclers', {
      'name': name,
      'phone': phone,
      'ci': ci,
      'materials': materials,
      'zone': zone,
      'experience': experience,
    });
  }

  Future<void> setRecyclerStatus(String id, String status) async {
    await _client.patch('/api/recyclers/$id/status', {'status': status});
  }

  /// El vecino califica a un reciclador (1 a 5 estrellas). Una por vecino.
  Future<Recycler> rateRecycler(String id, {required int stars, String comment = ''}) async {
    final data = await _client.post('/api/recyclers/$id/rate', {
      'stars': stars,
      'comment': comment,
    });
    return Recycler.fromJson(_map(data));
  }

  // ------------------------------------------------------- Recolección
  Future<List<Pickup>> pickups() async {
    final data = await _client.get('/api/pickups');
    return _list(data).map(Pickup.fromJson).toList();
  }

  Future<Pickup> pickupDetail(String id) async {
    final data = await _client.get('/api/pickups/$id');
    return Pickup.fromJson(_map(data));
  }

  Future<void> createPickup({
    required String address,
    required double lat,
    required double lng,
    required List<String> materials,
    String notes = '',
  }) async {
    await _client.post('/api/pickups', {
      'address': address,
      'lat': lat,
      'lng': lng,
      'materials': materials,
      'notes': notes,
    });
  }

  Future<Pickup> _pickupAction(String id, String action, [Map<String, dynamic>? body]) async {
    final data = await _client.post('/api/pickups/$id/$action', body ?? <String, dynamic>{});
    return Pickup.fromJson(_map(data));
  }

  Future<Pickup> claimPickup(String id, String scheduledFor) {
    return _pickupAction(id, 'claim', {'scheduledFor': scheduledFor});
  }

  Future<Pickup> assignPickup(String id, String operatorId, String scheduledFor) {
    return _pickupAction(id, 'assign', {
      'operatorId': operatorId,
      'scheduledFor': scheduledFor,
    });
  }

  Future<Pickup> completePickup(
    String id, {
    required double lat,
    required double lng,
    required String photoBase64,
  }) {
    return _pickupAction(id, 'complete', {
      'lat': lat,
      'lng': lng,
      'photoBase64': photoBase64,
    });
  }

  Future<Pickup> cancelPickup(String id) => _pickupAction(id, 'cancel');
  Future<Pickup> releasePickup(String id) => _pickupAction(id, 'release');

  Future<Pickup> reviewPickup(
    String id, {
    required int stars,
    List<String> tags = const [],
    String comment = '',
  }) {
    return _pickupAction(id, 'review', {
      'stars': stars,
      'tags': tags,
      'comment': comment,
    });
  }

  // ------------------------------------------------------ Notificaciones
  Future<List<AppNotification>> notifications() async {
    final data = await _client.get('/api/notifications');
    return _list(data).map(AppNotification.fromJson).toList();
  }

  Future<void> markNotificationRead(String id) async {
    await _client.patch('/api/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _client.patch('/api/notifications/read-all');
  }

  // ----------------------------------------------------------- Progreso
  Future<RecyclingProgress> progress() async {
    final data = await _client.get('/api/stats/progress');
    return RecyclingProgress.fromJson(_map(data));
  }

  // ------------------------------------------------------------- Perfil
  Future<Profile> profile() async {
    final data = await _client.get('/api/profile');
    return Profile.fromJson(_map(data));
  }

  Future<Profile> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final data = await _client.patch('/api/profile', {
      'name': name,
      'email': email,
      'phone': phone,
    });
    return Profile.fromJson(_map(data));
  }

  // ----------------------------------------------------------- Operador
  Future<OperatorTasks> operatorTasks() async {
    final data = await _client.get('/api/operator/tasks');
    return OperatorTasks.fromJson(_map(data));
  }

  Future<OperatorStats> operatorStats() async {
    final data = await _client.get('/api/operator/stats');
    return OperatorStats.fromJson(_map(data));
  }

  /// El operador explica una calificación que considera injusta.
  Future<void> appealRating(String ratingId, String text) async {
    await _client.post('/api/ratings/$ratingId/appeal', {'text': text});
  }

  // ------------------------------------------------------ Administración
  Future<AdminSummary> adminSummary() async {
    final data = await _client.get('/api/admin/summary');
    return AdminSummary.fromJson(_map(data));
  }

  Future<List<AuthUser>> adminUsers() async {
    final data = await _client.get('/api/admin/users');
    return _list(data).map(AuthUser.fromJson).toList();
  }

  Future<AuthUser> updateUser(
    String id, {
    String? role,
    bool? active,
    List<String>? zones,
  }) async {
    final body = <String, dynamic>{};
    if (role != null) body['role'] = role;
    if (active != null) body['active'] = active;
    if (zones != null) body['zones'] = zones;
    final data = await _client.patch('/api/admin/users/$id', body);
    return AuthUser.fromJson(_map(data));
  }

  Future<List<OperatorStats>> adminOperators() async {
    final data = await _client.get('/api/admin/operators');
    return _list(data).map(OperatorStats.fromJson).toList();
  }

  /// Solicitudes pendientes de vecinos que quieren ser operadores.
  Future<List<AuthUser>> operatorRequests() async {
    final data = await _client.get('/api/admin/operator-requests');
    return _list(data).map(AuthUser.fromJson).toList();
  }

  /// El admin aprueba (con las zonas confirmadas) o rechaza una solicitud.
  Future<void> decideOperatorRequest(
    String id, {
    required bool approve,
    List<String>? zones,
    String? reason,
  }) async {
    final body = <String, dynamic>{'status': approve ? 'aprobado' : 'rechazado'};
    if (zones != null) body['zones'] = zones;
    if (reason != null) body['reason'] = reason;
    await _client.patch('/api/admin/operator-requests/$id', body);
  }

  Future<List<RatingInfo>> adminRatings() async {
    final data = await _client.get('/api/admin/ratings');
    return _list(data).map(RatingInfo.fromJson).toList();
  }

  Future<void> reviewRating(String id, {bool? reviewed, String? adminNote}) async {
    final body = <String, dynamic>{};
    if (reviewed != null) body['reviewed'] = reviewed;
    if (adminNote != null) body['adminNote'] = adminNote;
    await _client.patch('/api/admin/ratings/$id', body);
  }
}
