#!/usr/bin/env python3
"""
Agrega los permisos que la app necesita y permite tráfico HTTP.
Ejecutar DESPUÉS de `flutter create --platforms=android .` (o de android/ios).

Uso (desde la carpeta mobile/):
    python tool/permisos.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MOBILE = os.path.dirname(HERE)


def patch_android():
    p = os.path.join(MOBILE, "android", "app", "src", "main", "AndroidManifest.xml")
    if not os.path.exists(p):
        print("  (android) No existe AndroidManifest.xml todavía. "
              "Corré primero: flutter create --platforms=android .")
        return
    s = open(p, encoding="utf-8").read()
    perms = (
        '    <uses-permission android:name="android.permission.INTERNET"/>\n'
        '    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n'
        '    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n'
        '    <uses-permission android:name="android.permission.CAMERA"/>\n'
    )
    if "ACCESS_FINE_LOCATION" not in s:
        s = s.replace("<application", perms + "    <application", 1)
    if "usesCleartextTraffic" not in s:
        s = s.replace("<application", '<application\n        android:usesCleartextTraffic="true"', 1)
    open(p, "w", encoding="utf-8").write(s)
    print("  (android) Permisos y HTTP agregados a AndroidManifest.xml  OK")


def patch_ios():
    p = os.path.join(MOBILE, "ios", "Runner", "Info.plist")
    if not os.path.exists(p):
        print("  (ios) No existe Info.plist todavía (normal si no vas a compilar iOS).")
        return
    s = open(p, encoding="utf-8").read()
    keys = (
        "\t<key>NSCameraUsageDescription</key>\n"
        "\t<string>EcoPaz usa la cámara para tomar la foto del reporte.</string>\n"
        "\t<key>NSLocationWhenInUseUsageDescription</key>\n"
        "\t<string>EcoPaz usa tu ubicación para marcar el punto en el mapa.</string>\n"
        "\t<key>NSAppTransportSecurity</key>\n"
        "\t<dict>\n\t\t<key>NSAllowsArbitraryLoads</key>\n\t\t<true/>\n\t</dict>\n"
    )
    if "NSCameraUsageDescription" not in s:
        s = s.replace("<dict>", "<dict>\n" + keys, 1)
        open(p, "w", encoding="utf-8").write(s)
        print("  (ios) Permisos agregados a Info.plist  OK")
    else:
        print("  (ios) Info.plist ya tenía los permisos.")


if __name__ == "__main__":
    print("Preparando permisos de EcoPaz...")
    patch_android()
    patch_ios()
    print("Listo.")
