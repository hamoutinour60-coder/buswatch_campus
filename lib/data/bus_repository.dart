// Couche d'accès aux données SQLite pour lire les lignes/arrêts et gérer les signalements
import 'package:sqflite/sqflite.dart';

import '../models/bus_line.dart';
import '../models/bus_stop.dart';
import '../models/report.dart';
import 'db_helper.dart';

/// Dépôt de données : toutes les requêtes passent par ici.
/// Les écrans ne parlent jamais directement à SQLite.
class BusRepository {
  BusRepository._();
  static final BusRepository instance = BusRepository._();

  Future<Database> get _db => DbHelper.instance.database;

  // Requête commune : signalement + infos de la ligne et de l'arrêt.
  static const _reportSelect = '''
    SELECT r.*, l.code AS line_code, l.color_hex AS line_color,
           s.name AS stop_name, s.stop_order AS stop_order
    FROM reports r
    JOIN bus_lines l ON l.id = r.line_id
    JOIN bus_stops s ON s.id = r.stop_id
  ''';

  // ---------------------------------------------------------------- Lignes

  Future<List<BusLine>> getLines() async {
    final rows = await (await _db).query('bus_lines', orderBy: 'code');
    return rows.map(BusLine.fromMap).toList();
  }

  Future<BusLine?> getLine(int id) async {
    final rows =
        await (await _db).query('bus_lines', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : BusLine.fromMap(rows.first);
  }

  // ---------------------------------------------------------------- Arrêts

  Future<List<BusStop>> getStops(int lineId) async {
    final rows = await (await _db).query(
      'bus_stops',
      where: 'line_id = ?',
      whereArgs: [lineId],
      orderBy: 'stop_order ASC',
    );
    return rows.map(BusStop.fromMap).toList();
  }

  Future<List<BusStop>> getAllStops() async {
    final rows =
        await (await _db).query('bus_stops', orderBy: 'line_id, stop_order');
    return rows.map(BusStop.fromMap).toList();
  }

  // ---------------------------------------------------------- Signalements

  /// Derniers signalements (toutes lignes ou une ligne), masqués exclus.
  Future<List<Report>> getRecentReports({
    int? lineId,
    int limit = 20,
    bool includeHidden = false,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (lineId != null) {
      where.add('r.line_id = ?');
      args.add(lineId);
    }
    if (!includeHidden) {
      where.add('r.downvotes < ?');
      args.add(kHideThreshold);
    }
    final sql = StringBuffer(_reportSelect);
    if (where.isNotEmpty) sql.write(' WHERE ${where.join(' AND ')}');
    sql.write(' ORDER BY r.created_at DESC LIMIT ?');
    args.add(limit);

    final rows = await (await _db).rawQuery(sql.toString(), args);
    return rows.map(Report.fromMap).toList();
  }

  /// Dernier signalement visible d'une ligne, s'il est assez récent
  /// pour servir au calcul d'ETA.
  Future<Report?> getLatestReportForLine(
    int lineId, {
    Duration maxAge = const Duration(minutes: 60),
  }) async {
    final since = DateTime.now().subtract(maxAge).toIso8601String();
    final rows = await (await _db).rawQuery(
      '$_reportSelect WHERE r.line_id = ? AND r.downvotes < ? AND r.created_at >= ? '
      'ORDER BY r.created_at DESC LIMIT 1',
      [lineId, kHideThreshold, since],
    );
    return rows.isEmpty ? null : Report.fromMap(rows.first);
  }

  Future<int> addReport(Report report) async {
    return (await _db).insert('reports', report.toMap());
  }

  /// Date du dernier signalement de cet utilisateur sur cette ligne
  /// (utilisé par le contrôle anti-spam).
  Future<DateTime?> lastReportTimeByUser(int lineId, String userId) async {
    final rows = await (await _db).query(
      'reports',
      columns: ['created_at'],
      where: 'line_id = ? AND author_id = ?',
      whereArgs: [lineId, userId],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DateTime.parse(rows.first['created_at'] as String);
  }

  // ----------------------------------------------------------------- Votes

  /// Votes de l'utilisateur : { reportId : +1 / -1 }
  Future<Map<int, int>> getUserVotes(String userId) async {
    final rows = await (await _db)
        .query('report_votes', where: 'user_id = ?', whereArgs: [userId]);
    return {
      for (final r in rows) (r['report_id'] as int): (r['value'] as int),
    };
  }

  /// Vote +1 / -1. Re-cliquer sur le même vote l'annule,
  /// cliquer sur l'autre le remplace. Les compteurs sont mis à jour
  /// dans une transaction.
  Future<void> vote(int reportId, String userId, int value) async {
    assert(value == 1 || value == -1);
    final db = await _db;
    await db.transaction((txn) async {
      final existing = await txn.query('report_votes',
          where: 'report_id = ? AND user_id = ?', whereArgs: [reportId, userId]);
      final old = existing.isEmpty ? 0 : existing.first['value'] as int;
      final newValue = old == value ? 0 : value; // toggle

      if (newValue == 0) {
        await txn.delete('report_votes',
            where: 'report_id = ? AND user_id = ?',
            whereArgs: [reportId, userId]);
      } else {
        await txn.insert(
          'report_votes',
          {'report_id': reportId, 'user_id': userId, 'value': newValue},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      final upDelta = (newValue == 1 ? 1 : 0) - (old == 1 ? 1 : 0);
      final downDelta = (newValue == -1 ? 1 : 0) - (old == -1 ? 1 : 0);
      await txn.rawUpdate(
        'UPDATE reports SET upvotes = MAX(0, upvotes + ?), '
        'downvotes = MAX(0, downvotes + ?) WHERE id = ?',
        [upDelta, downDelta, reportId],
      );
    });
  }

  // ----------------------------------------------------------- Statistiques

  /// Nombre de signalements par état (masqués exclus).
  Future<Map<BusStatus, int>> statusDistribution() async {
    final rows = await (await _db).rawQuery(
      'SELECT status, COUNT(*) AS n FROM reports WHERE downvotes < ? GROUP BY status',
      [kHideThreshold],
    );
    final result = {for (final s in BusStatus.values) s: 0};
    for (final r in rows) {
      result[BusStatus.fromCode(r['status'] as String)] = r['n'] as int;
    }
    return result;
  }

  /// Affluence moyenne par tranche de 2 h (07h-09h, 09h-11h, ...).
  /// Clé = heure de début de la tranche.
  Future<Map<int, double>> crowdByTimeSlot() async {
    final rows = await (await _db).query('reports',
        columns: ['crowd_level', 'created_at'],
        where: 'downvotes < ?',
        whereArgs: [kHideThreshold]);
    final sums = <int, int>{};
    final counts = <int, int>{};
    for (final r in rows) {
      final hour = DateTime.parse(r['created_at'] as String).hour;
      if (hour < 7 || hour >= 21) continue;
      final slot = 7 + ((hour - 7) ~/ 2) * 2;
      sums[slot] = (sums[slot] ?? 0) + (r['crowd_level'] as int);
      counts[slot] = (counts[slot] ?? 0) + 1;
    }
    return {
      for (var slot = 7; slot < 21; slot += 2)
        slot: counts[slot] == null ? 0 : sums[slot]! / counts[slot]!,
    };
  }
}
