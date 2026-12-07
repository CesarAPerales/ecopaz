// ignore_for_file: avoid_print  (es un script de consola: imprimir en pantalla es correcto)
// Configura Android e iOS: permisos de ubicación/cámara/internet y permiso
// para conectar con el backend local (http). NO necesita ninguna API key.
//
// Ejecútalo UNA vez, dentro de la carpeta "mobile", después de `flutter create`:
//
//   dart run tool/configure_platforms.dart
//
// Es seguro ejecutarlo varias veces (no duplica nada).
import 'dart:io';

void main() {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Ejecuta este comando dentro de la carpeta "mobile".');
    exit(66);
  }

  final androidOk = _patchAndroid();
  final iosOk = _patchIos();

  if (!androidOk && !iosOk) {
    stderr.writeln(
      '\nNo se encontró android/ ni ios/. Primero ejecuta:\n'
      '  flutter create --platforms=android --org bo.chuquiago '
      '--project-name chuquiago_recicla .',
    );
    exit(1);
  }
  print('\n✅ Listo. Ahora ejecuta: flutter pub get && flutter run');
}

bool _patchAndroid() {
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!manifest.existsSync()) {
    print('⚠️  Android: no se encontró el proyecto, se omite.');
    return false;
  }
  var s = manifest.readAsStringSync();

  const permissions = [
    'android.permission.INTERNET',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.ACCESS_COARSE_LOCATION',
  ];
  for (final permission in permissions) {
    if (!s.contains('android:name="$permission"')) {
      s = s.replaceFirstMapped(
        RegExp(r'<manifest[^>]*>'),
        (m) => '${m[0]}\n    <uses-permission android:name="$permission"/>',
      );
    }
  }

  // Permite http:// (backend local en desarrollo).
  if (!s.contains('usesCleartextTraffic')) {
    s = s.replaceFirst(
      '<application',
      '<application\n        android:usesCleartextTraffic="true"',
    );
  }

  s = s.replaceFirst(
    'android:label="chuquiago_recicla"',
    'android:label="EcoPaz"',
  );

  manifest.writeAsStringSync(s);
  print('✅ Android configurado (permisos y http local).');
  return true;
}

bool _patchIos() {
  final plistFile = File('ios/Runner/Info.plist');
  if (!plistFile.existsSync()) {
    print('ℹ️  iOS: no se encontró el proyecto, se omite (normal en Windows).');
    return false;
  }
  var plist = plistFile.readAsStringSync();

  const texts = {
    'NSLocationWhenInUseUsageDescription':
        'Usamos tu ubicación para mostrar los puntos de reciclaje cercanos y ubicar la basura que reportas en La Paz.',
    'NSCameraUsageDescription':
        'Necesitamos la cámara para tomar fotos de la basura que reportas.',
    'NSPhotoLibraryUsageDescription':
        'Necesitamos acceder a tus fotos para adjuntarlas a tus reportes de basura.',
  };
  texts.forEach((name, text) {
    if (!plist.contains('<key>$name</key>')) {
      plist = _insertBeforeLastDict(
        plist,
        '\t<key>$name</key>\n\t<string>$text</string>\n',
      );
    }
  });

  if (!plist.contains('NSAppTransportSecurity')) {
    plist = _insertBeforeLastDict(
      plist,
      '\t<key>NSAppTransportSecurity</key>\n'
          '\t<dict>\n'
          '\t\t<key>NSAllowsLocalNetworking</key>\n'
          '\t\t<true/>\n'
          '\t</dict>\n',
    );
  }
  plistFile.writeAsStringSync(plist);
  print('✅ iOS configurado (permisos y red local).');
  return true;
}

String _insertBeforeLastDict(String plist, String block) {
  final index = plist.lastIndexOf('</dict>');
  if (index < 0) return plist;
  return plist.substring(0, index) + block + plist.substring(index);
}
