// Modèle représentant un arrêt de bus ordonné et la durée depuis l'arrêt précédent
/// Un arrêt d'une ligne (table `bus_stops`).
class BusStop {
  final int? id;
  final int lineId;
  final String name;
  final int stopOrder; // 1, 2, 3 ...
  final int minsFromPrev; // durée depuis l'arrêt précédent (0 pour le premier)

  const BusStop({
    this.id,
    required this.lineId,
    required this.name,
    required this.stopOrder,
    required this.minsFromPrev,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'line_id': lineId,
        'name': name,
        'stop_order': stopOrder,
        'mins_from_prev': minsFromPrev,
      };

  factory BusStop.fromMap(Map<String, dynamic> map) => BusStop(
        id: map['id'] as int?,
        lineId: map['line_id'] as int,
        name: map['name'] as String,
        stopOrder: map['stop_order'] as int,
        minsFromPrev: map['mins_from_prev'] as int,
      );
}
