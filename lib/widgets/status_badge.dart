import 'package:flutter/material.dart';

import '../models/report.dart';

/// Pastille colorée qui affiche l'état du bus (Passage, Complet, Retard, Panne).
class StatusBadge extends StatelessWidget {
  final BusStatus status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: status.color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}

/// Affluence : 3 petits bonhommes, colorés selon le niveau (1 à 3).
class CrowdIndicator extends StatelessWidget {
  final int level;
  const CrowdIndicator({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 3; i++)
          Icon(
            Icons.person,
            size: 16,
            color: i <= level ? Colors.indigo : Colors.grey.shade300,
          ),
      ],
    );
  }
}

/// Transforme une date en texte : « il y a 5 min », « il y a 2 h »...
String timeAgo(DateTime date) {
  final duree = DateTime.now().difference(date);
  if (duree.inMinutes < 1) return "à l'instant";
  if (duree.inMinutes < 60) return 'il y a ${duree.inMinutes} min';
  if (duree.inHours < 24) return 'il y a ${duree.inHours} h';
  return 'il y a ${duree.inDays} j';
}
