/// "hace 5 min", "hace 3 h", "hace 2 días"...
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inSeconds < 60) return 'justo ahora';
  if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'hace ${diff.inHours} h';
  if (diff.inDays < 30) {
    final d = diff.inDays;
    return d == 1 ? 'hace 1 día' : 'hace $d días';
  }
  final months = (diff.inDays / 30).floor();
  return months <= 1 ? 'hace 1 mes' : 'hace $months meses';
}

/// Estado de un reporte o recolección en texto legible.
String statusLabel(String status) {
  switch (status) {
    case 'pendiente':
      return 'Pendiente';
    case 'asignado':
      return 'Asignado';
    case 'en_camino':
      return 'En camino';
    case 'por_confirmar':
      return 'Por confirmar';
    case 'cerrado':
      return 'Cerrado';
    case 'reabierto':
      return 'Reabierto';
    case 'invalido':
      return 'Inválido';
    case 'no_resuelto':
      return 'No resuelto';
    case 'solicitada':
      return 'Solicitada';
    case 'programada':
      return 'Programada';
    case 'completada':
      return 'Completada';
    case 'cancelada':
      return 'Cancelada';
    default:
      return status;
  }
}

/// Texto de cada paso del historial.
String actionLabel(String action) {
  switch (action) {
    case 'creado':
      return 'Reporte creado';
    case 'tomado':
      return 'Tomado por un operador';
    case 'asignado_por_admin':
      return 'Asignado por el administrador';
    case 'en_camino':
      return 'El operador va en camino';
    case 'resuelto':
      return 'Marcado como resuelto';
    case 'confirmado':
      return 'Confirmado por el vecino';
    case 'cierre_automatico':
      return 'Cerrado automáticamente';
    case 'reabierto':
      return 'Reabierto por el vecino';
    case 'no_resuelto':
      return 'No se pudo resolver';
    case 'invalido':
      return 'Marcado como inválido';
    case 'liberado':
      return 'Devuelto a la cola';
    case 'liberado_automatico':
      return 'Devuelto a la cola por inactividad';
    case 'apoyo':
      return 'Otro vecino apoyó el reporte';
    case 'solicitada':
      return 'Recolección solicitada';
    case 'tomada':
      return 'Recolección programada';
    case 'asignada_por_admin':
      return 'Asignada por el administrador';
    case 'completada':
      return 'Recolección realizada';
    case 'cancelada':
      return 'Cancelada por el vecino';
    case 'liberada':
      return 'Devuelta a la cola';
    case 'calificada':
      return 'Servicio calificado';
    default:
      return action;
  }
}

/// Etiquetas de calificación (las claves coinciden con el backend).
const Map<String, String> ratingTagLabels = {
  'rapido': 'Rápido',
  'amable': 'Amable',
  'profesional': 'Profesional',
  'tardo_mucho': 'Tardó mucho',
  'no_vino': 'No vino',
  'dejo_sucio': 'Dejó sucio',
  'mal_trato': 'Mal trato',
};

/// Etiquetas positivas y negativas, para mostrarlas en ese orden al calificar.
const List<String> positiveTags = ['rapido', 'amable', 'profesional'];
const List<String> negativeTags = ['tardo_mucho', 'no_vino', 'dejo_sucio', 'mal_trato'];

/// "2026-10-15" → "15/10/2026"
String formatDate(String? isoDate) {
  if (isoDate == null || isoDate.length < 10) return '—';
  final parts = isoDate.substring(0, 10).split('-');
  if (parts.length != 3) return isoDate;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// DateTime → "AAAA-MM-DD" (para enviar al backend).
String toApiDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}
