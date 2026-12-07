import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_user.dart';

/// Sesión actual: token guardado en el dispositivo + usuario en memoria.
/// La app escucha [user] para mostrar el login o la pantalla principal.
class AuthSession {
  AuthSession._();

  static const String _key = 'auth_token';

  static final ValueNotifier<AuthUser?> user = ValueNotifier<AuthUser?>(null);
  static String? _token;

  static String? get token => _token;

  /// Lee el token guardado (si existe).
  static Future<void> loadToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_key);
    } catch (_) {
      _token = null;
    }
  }

  static Future<void> start(String token, AuthUser authUser) async {
    _token = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, token);
    } catch (_) {
      // Si no se puede guardar, la sesión dura mientras la app esté abierta.
    }
    user.value = authUser;
  }

  static Future<void> end() async {
    _token = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {
      // Nada que hacer.
    }
    user.value = null;
  }

  /// El servidor rechazó el token (venció o la cuenta fue desactivada).
  static void expire() {
    if (_token == null) return;
    unawaited(end());
  }
}
