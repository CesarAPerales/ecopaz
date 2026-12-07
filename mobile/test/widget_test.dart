import 'dart:convert';

import 'package:chuquiago_recicla/core/constants/waste_categories.dart';
import 'package:chuquiago_recicla/core/utils/formatters.dart';
import 'package:chuquiago_recicla/core/utils/geo_utils.dart';
import 'package:chuquiago_recicla/data/models/auth_user.dart';
import 'package:chuquiago_recicla/data/models/operator_tasks.dart';
import 'package:chuquiago_recicla/data/models/pickup.dart';
import 'package:chuquiago_recicla/data/models/rating_info.dart';
import 'package:chuquiago_recicla/data/models/report.dart';
import 'package:chuquiago_recicla/data/models/zone_stat.dart';
import 'package:chuquiago_recicla/data/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, int status) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('geo_utils', () {
    test('Plaza Murillo está dentro de La Paz', () {
      expect(isInsideLaPaz(-16.4957, -68.1336), isTrue);
    });

    test('Santa Cruz y Cochabamba están fuera de La Paz', () {
      expect(isInsideLaPaz(-17.7833, -63.1821), isFalse);
      expect(isInsideLaPaz(-17.3895, -66.1568), isFalse);
    });

    test('distanceMeters devuelve 0 para el mismo punto', () {
      expect(distanceMeters(-16.5, -68.1, -16.5, -68.1), closeTo(0, 0.001));
    });

    test('distanceMeters ~111 km por cada grado de latitud', () {
      expect(distanceMeters(-16.0, -68.0, -17.0, -68.0), closeTo(111195, 500));
    });

    test('formatDistance', () {
      expect(formatDistance(850), '850 m');
      expect(formatDistance(1400), '1.4 km');
    });
  });

  group('formatters', () {
    final now = DateTime(2026, 10, 9, 12);

    test('timeAgo', () {
      expect(timeAgo(now.subtract(const Duration(seconds: 10)), now: now), 'justo ahora');
      expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), 'hace 5 min');
      expect(timeAgo(now.subtract(const Duration(hours: 3)), now: now), 'hace 3 h');
      expect(timeAgo(now.subtract(const Duration(days: 1)), now: now), 'hace 1 día');
      expect(timeAgo(now.subtract(const Duration(days: 4)), now: now), 'hace 4 días');
    });

    test('statusLabel y actionLabel', () {
      expect(statusLabel('pendiente'), 'Pendiente');
      expect(statusLabel('en_camino'), 'En camino');
      expect(statusLabel('por_confirmar'), 'Por confirmar');
      expect(statusLabel('programada'), 'Programada');
      expect(actionLabel('cierre_automatico'), 'Cerrado automáticamente');
      expect(actionLabel('algo_nuevo'), 'algo_nuevo');
    });

    test('formatDate y toApiDate', () {
      expect(formatDate('2026-10-15'), '15/10/2026');
      expect(formatDate(null), '—');
      expect(toApiDate(DateTime(2026, 3, 5)), '2026-03-05');
    });
  });

  group('WasteCategory', () {
    test('fromKey conoce las claves y cae en "otros"', () {
      expect(WasteCategory.fromKey('vidrio').label, 'Vidrio');
      expect(WasteCategory.fromKey('desconocido').key, 'otros');
    });
  });

  group('modelos', () {
    test('Report.fromJson', () {
      final r = Report.fromJson({
        'id': 'r1',
        'category': 'plastico',
        'description': 'Botellas',
        'lat': -16.4957,
        'lng': -68.1336,
        'address': '',
        'zone': 'Centro',
        'photoUrl': '/uploads/a.jpg',
        'status': 'pendiente',
        'createdAt': '2026-10-09T10:00:00.000Z',
      });
      expect(r.zone, 'Centro');
      expect(r.photoFullUrl, endsWith('/uploads/a.jpg'));
    });

    test('Report.fromJson con historial y calificación', () {
      final r = Report.fromJson({
        'id': 'r9',
        'category': 'vidrio',
        'lat': -16.5,
        'lng': -68.12,
        'zone': 'Cotahuma',
        'status': 'por_confirmar',
        'createdAt': '2026-10-09T10:00:00.000Z',
        'userId': 'u3',
        'resolvedBy': 'u2',
        'priority': 3,
        'supportCount': 2,
        'evidencePhotoUrl': '/uploads/e.jpg',
        'history': [
          {'id': 'h1', 'action': 'creado', 'actorName': 'Vecino', 'actorRole': 'vecino', 'createdAt': '2026-10-09T10:00:00.000Z'},
        ],
        'rating': {
          'id': 'rt1',
          'entityType': 'report',
          'entityId': 'r9',
          'stars': 4,
          'tags': ['rapido'],
          'comment': 'Bien',
          'appeal': null,
          'reviewed': false,
          'createdAt': '2026-10-09T11:00:00.000Z',
        },
      });
      expect(r.history.single.action, 'creado');
      expect(r.rating!.stars, 4);
      expect(r.priority, 3);
      expect(r.evidenceFullUrl, endsWith('/uploads/e.jpg'));
    });

    test('Pickup y OperatorTasks', () {
      final pickupJson = {
        'id': 'p1',
        'address': 'Av. Arce',
        'lat': -16.51,
        'lng': -68.12,
        'zone': 'Cotahuma',
        'materials': ['vidrio'],
        'status': 'programada',
        'scheduledFor': '2026-10-20',
        'createdAt': '2026-10-09T10:00:00.000Z',
      };
      expect(Pickup.fromJson(pickupJson).scheduledFor, '2026-10-20');
      final tasks = OperatorTasks.fromJson({
        'zones': ['Sur'],
        'reports': {'mine': [], 'available': []},
        'pickups': {'mine': [pickupJson], 'available': []},
      });
      expect(tasks.mineCount, 1);
      expect(tasks.availableCount, 0);
    });

    test('RatingSummary.fromJson', () {
      final s = RatingSummary.fromJson({
        'count': 3,
        'average': 4.3,
        'distribution': {'1': 0, '2': 0, '3': 1, '4': 0, '5': 2},
        'tags': {'rapido': 2},
      });
      expect(s.distribution[5], 2);
      expect(s.tags['rapido'], 2);
      expect(s.average, 4.3);
    });

    test('ZoneStat.fromJson', () {
      final z = ZoneStat.fromJson({
        'zone': 'Sur',
        'center': {'lat': -16.54, 'lng': -68.085},
        'total': 3,
        'pending': 2,
        'inProgress': 1,
        'resolved': 0,
        'severity': 'alta',
      });
      expect(z.pending, 2);
      expect(z.severity, 'alta');
    });
  });

  group('AuthUser', () {
    test('roles y permisos', () {
      AuthUser build(String role) =>
          AuthUser.fromJson({'id': 'u', 'name': 'N', 'email': 'e@e.bo', 'role': role});
      expect(build('vecino').isStaff, isFalse);
      expect(build('operador').isStaff, isTrue);
      expect(build('operador').isAdmin, isFalse);
      expect(build('admin').isAdmin, isTrue);
      expect(build('admin').roleLabel, 'Administrador');
    });
  });

  group('ApiClient', () {
    test('devuelve el campo data', () async {
      final api = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((_) async => _json({'ok': true, 'data': {'x': 1}}, 200)),
      );
      final data = await api.get('/api/algo') as Map<String, dynamic>;
      expect(data['x'], 1);
    });

    test('convierte errores del backend en ApiException', () async {
      final api = ApiClient(
        baseUrl: 'http://test',
        client: MockClient(
          (_) async => _json({
            'ok': false,
            'error': {
              'message': 'Solo se permiten reportes dentro de la ciudad de La Paz.',
              'details': {'code': 'OUTSIDE_LA_PAZ', 'reportId': 'r7'},
            },
          }, 400),
        ),
      );
      expect(
        () => api.post('/api/reports', {'lat': 1, 'lng': 2}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'OUTSIDE_LA_PAZ')
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.details?['reportId'], 'details', 'r7'),
        ),
      );
    });
  });
}
