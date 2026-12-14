// Initialisation de la base de données avec des lignes, arrêts et rapports de démonstration
import 'dart:math';

import 'package:sqflite/sqflite.dart';

/// Jeu de données initial : 4 lignes, 5 à 7 arrêts par ligne,
/// et un historique de signalements pour alimenter l'écran statistiques.
class DemoSeeder {
  DemoSeeder._();

  /// (code, nom, couleur, [ (arrêt, minutes depuis l'arrêt précédent) ])
  static const List<(String, String, String, List<(String, int)>)> _lines = [
    (
      'L1',
      'Gare — Centre-Ville — EST Nador',
      '#1E3A8A',
      [
        ('Gare', 0),
        ('Centre-Ville', 5),
        ('Bibliothèque', 6),
        ('Cité U', 8),
        ('Faculté', 4),
        ('EST Nador', 5),
      ],
    ),
    (
      'L2',
      'Selouane — Cité U — Faculté Pluridisciplinaire',
      '#0F766E',
      [
        ('Selouane Centre', 0),
        ('Hôpital', 7),
        ('Rond-point Ouled Mimoun', 5),
        ('Cité U', 6),
        ('Faculté Pluridisciplinaire', 4),
      ],
    ),
    (
      'L3',
      'Beni Ensar — Corniche — EST Nador',
      '#B45309',
      [
        ('Beni Ensar', 0),
        ('Port', 6),
        ('Corniche', 5),
        ('Centre-Ville', 4),
        ('Bibliothèque', 6),
        ('Restaurant U', 3),
        ('EST Nador', 4),
      ],
    ),
    (
      'L4',
      'Al Aroui — Campus Universitaire',
      '#7C3AED',
      [
        ('Al Aroui Centre', 0),
        ('Zeghanghane', 9),
        ('Gare Routière', 7),
        ('Cité U', 6),
        ('Campus Universitaire', 5),
        ('EST Nador', 3),
      ],
    ),
  ];

  static Future<void> seed(Database db) async {
    final batch = db.batch();
    final stopIdsByLine = <int, List<int>>{};

    var lineId = 0;
    var stopId = 0;
    for (final (code, name, color, stops) in _lines) {
      lineId++;
      batch.insert('bus_lines', {
        'id': lineId,
        'code': code,
        'name': name,
        'color_hex': color,
      });
      var order = 0;
      for (final (stopName, mins) in stops) {
        stopId++;
        order++;
        batch.insert('bus_stops', {
          'id': stopId,
          'line_id': lineId,
          'name': stopName,
          'stop_order': order,
          'mins_from_prev': mins,
        });
        stopIdsByLine.putIfAbsent(lineId, () => []).add(stopId);
      }
    }

    // Historique « démo » sur les 7 derniers jours (pour les statistiques).
    // Seed fixe => mêmes données à chaque installation.
    final rnd = Random(42);
    final now = DateTime.now();
    const statuses = ['PASSAGE', 'PASSAGE', 'PASSAGE', 'COMPLET', 'RETARD', 'PANNE'];
    for (var i = 0; i < 80; i++) {
      final l = 1 + rnd.nextInt(_lines.length);
      final stops = stopIdsByLine[l]!;
      final day = now.subtract(Duration(days: 1 + rnd.nextInt(7)));
      final hour = 7 + rnd.nextInt(12); // 07h → 18h
      final created = DateTime(day.year, day.month, day.day, hour, rnd.nextInt(60));
      // Plus de monde aux heures de pointe (8h-10h et 12h-14h)
      final peak = (hour >= 8 && hour < 10) || (hour >= 12 && hour < 14);
      final crowd = peak ? 2 + rnd.nextInt(2) : 1 + rnd.nextInt(2);
      batch.insert('reports', {
        'line_id': l,
        'stop_id': stops[rnd.nextInt(stops.length)],
        'status': statuses[rnd.nextInt(statuses.length)],
        'crowd_level': crowd,
        'created_at': created.toIso8601String(),
        'author_id': 'demo-${rnd.nextInt(20)}',
        'upvotes': rnd.nextInt(4),
        // Certains signalements ont déjà 2 votes négatifs :
        // un seul -1 de plus suffit à les masquer (pratique pour la démo).
        'downvotes': rnd.nextInt(3),
      });
    }

    await batch.commit(noResult: true);
  }
}
