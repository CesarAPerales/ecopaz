import 'package:flutter/material.dart';

/// Color asociado a cada estado (reportes y recolecciones).
Color statusColor(String status) {
  switch (status) {
    case 'pendiente':
    case 'solicitada':
      return const Color(0xFFE53935);
    case 'reabierto':
    case 'no_resuelto':
      return const Color(0xFFFF7043);
    case 'asignado':
    case 'programada':
      return const Color(0xFFFFB300);
    case 'en_camino':
      return const Color(0xFF29B6F6);
    case 'por_confirmar':
      return const Color(0xFFAB47BC);
    case 'cerrado':
    case 'completada':
      return const Color(0xFF43A047);
    case 'invalido':
    case 'cancelada':
      return const Color(0xFF9E9E9E);
    default:
      return Colors.white70;
  }
}
