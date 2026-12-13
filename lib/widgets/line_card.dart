import 'package:flutter/material.dart';

import '../models/bus_line.dart';

/// Carte d'une ligne de bus dans la liste de l'accueil.
class LineCard extends StatelessWidget {
  final BusLine line;
  final int stopCount;
  final VoidCallback onTap;

  const LineCard({
    super.key,
    required this.line,
    required this.stopCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: onTap,
        // Rond coloré avec le code de la ligne (L1, L2...)
        leading: CircleAvatar(
          backgroundColor: line.color,
          child: Text(line.code, style: const TextStyle(color: Colors.white)),
        ),
        title: Text(line.name),
        subtitle: Text('$stopCount arrêts'),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
