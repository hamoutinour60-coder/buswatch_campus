import 'package:flutter/material.dart';

import '../models/bus_line.dart';

/// Carte d'une ligne dans le catalogue (écran d'accueil).
class LineCard extends StatelessWidget {
  final BusLine line;
  final int stopCount;
  final String? matchedStop; // arrêt trouvé par la recherche
  final VoidCallback onTap;

  const LineCard({
    super.key,
    required this.line,
    required this.stopCount,
    required this.onTap,
    this.matchedStop,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: line.color,
          foregroundColor: Colors.white,
          child: Text(line.code,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        title: Text(line.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          matchedStop != null
              ? 'Dessert : $matchedStop'
              : '$stopCount arrêts',
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
