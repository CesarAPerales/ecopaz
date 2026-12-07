import 'package:flutter/material.dart';

import '../../data/models/auth_user.dart';
import '../../data/services/auth_session.dart';
import '../../navigation/main_shell.dart';
import 'login_screen.dart';

/// Muestra el login si no hay sesión, o la app si ya iniciaste sesión.
/// Cambia solo cuando inicias o cierras sesión.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthUser?>(
      valueListenable: AuthSession.user,
      builder: (context, user, _) {
        if (user == null) return const LoginScreen();
        return MainShell(key: ValueKey<String>(user.id));
      },
    );
  }
}
