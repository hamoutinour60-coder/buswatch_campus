// Modèle de données représentant une ligne de bus avec ses méthodes toMap et fromMap
import 'package:flutter/material.dart';

/// Une ligne de bus (table `bus_lines`).
class BusLine {
  final int? id;
  final String code; // ex : "L1"
  final String name; // ex : "Gare — Centre-Ville — EST Nador"
  final String colorHex; // ex : "#1E3A8A"

  const BusLine({
    this.id,
    required this.code,
    required this.name,
    required this.colorHex,
  });

  /// Convertit "#RRGGBB" en Color Flutter.
  Color get color {
    final hex = colorHex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'code': code,
        'name': name,
        'color_hex': colorHex,
      };

  factory BusLine.fromMap(Map<String, dynamic> map) => BusLine(
        id: map['id'] as int?,
        code: map['code'] as String,
        name: map['name'] as String,
        colorHex: map['color_hex'] as String,
      );
}
