// Modèle représentant un signalement envoyé par un étudiant (statut, affluence, votes)
import 'package:flutter/material.dart';

/// Les 4 états possibles d'un bus.
enum BusStatus {
  passage('PASSAGE', 'Passage', Icons.directions_bus, Color(0xFF16A34A)),
  complet('COMPLET', 'Complet', Icons.groups, Color(0xFFEA580C)),
  retard('RETARD', 'Retard', Icons.schedule, Color(0xFFCA8A04)),
  panne('PANNE', 'Panne', Icons.car_crash, Color(0xFFDC2626));

  final String code; // valeur stockée en base
  final String label; // texte affiché
  final IconData icon;
  final Color color;

  const BusStatus(this.code, this.label, this.icon, this.color);

  static BusStatus fromCode(String code) =>
      BusStatus.values.firstWhere((s) => s.code == code,
          orElse: () => BusStatus.passage);
}

/// Libellés du niveau d'affluence (1 à 3).
String crowdLabel(int level) {
  switch (level) {
    case 1:
      return 'Faible';
    case 2:
      return 'Moyenne';
    default:
      return 'Élevée';
  }
}

/// Seuil de masquage automatique (groupes de 5).
const int kHideThreshold = 3;

/// Un signalement (table `reports`).
class Report {
  final int? id;
  final int lineId;
  final int stopId;
  final BusStatus status;
  final int crowdLevel; // 1..3
  final DateTime createdAt;
  final String authorId;
  final int upvotes;
  final int downvotes;

  // Champs « joints » (lecture seulement, pour l'affichage)
  final String? lineCode;
  final String? lineColorHex;
  final String? stopName;
  final int? stopOrder;

  const Report({
    this.id,
    required this.lineId,
    required this.stopId,
    required this.status,
    required this.crowdLevel,
    required this.createdAt,
    required this.authorId,
    this.upvotes = 0,
    this.downvotes = 0,
    this.lineCode,
    this.lineColorHex,
    this.stopName,
    this.stopOrder,
  });

  bool get isHidden => downvotes >= kHideThreshold;

  /// Âge du signalement par rapport à maintenant.
  Duration age([DateTime? now]) => (now ?? DateTime.now()).difference(createdAt);

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'line_id': lineId,
        'stop_id': stopId,
        'status': status.code,
        'crowd_level': crowdLevel,
        'created_at': createdAt.toIso8601String(),
        'author_id': authorId,
        'upvotes': upvotes,
        'downvotes': downvotes,
      };

  factory Report.fromMap(Map<String, dynamic> map) => Report(
        id: map['id'] as int?,
        lineId: map['line_id'] as int,
        stopId: map['stop_id'] as int,
        status: BusStatus.fromCode(map['status'] as String),
        crowdLevel: map['crowd_level'] as int,
        createdAt: DateTime.parse(map['created_at'] as String),
        authorId: (map['author_id'] as String?) ?? 'inconnu',
        upvotes: (map['upvotes'] as int?) ?? 0,
        downvotes: (map['downvotes'] as int?) ?? 0,
        lineCode: map['line_code'] as String?,
        lineColorHex: map['line_color'] as String?,
        stopName: map['stop_name'] as String?,
        stopOrder: map['stop_order'] as int?,
      );
}
