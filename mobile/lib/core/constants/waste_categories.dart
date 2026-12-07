import 'package:flutter/material.dart';

/// Tipo de residuo (las claves coinciden con las del backend).
class WasteCategory {
  const WasteCategory(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static const plastico = WasteCategory('plastico', 'Plástico', Icons.local_drink);
  static const vidrio = WasteCategory('vidrio', 'Vidrio', Icons.wine_bar);
  static const papel = WasteCategory('papel', 'Papel', Icons.description);
  static const metal = WasteCategory('metal', 'Metal', Icons.build);
  static const organico = WasteCategory('organico', 'Orgánico', Icons.eco);
  static const escombros = WasteCategory('escombros', 'Escombros', Icons.construction);
  static const otros = WasteCategory('otros', 'Otros', Icons.delete_outline);

  /// Categorías disponibles al reportar basura.
  static const List<WasteCategory> reportable = [
    plastico,
    vidrio,
    papel,
    metal,
    organico,
    escombros,
    otros,
  ];

  /// Materiales reciclables (recicladores y recolección).
  static const List<WasteCategory> recyclable = [
    plastico,
    vidrio,
    papel,
    metal,
    organico,
  ];

  static WasteCategory fromKey(String key) {
    return reportable.firstWhere(
      (c) => c.key == key,
      orElse: () => otros,
    );
  }
}
