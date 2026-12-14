// Création et gestion de la base de données locale SQLite (tables bus_lines, bus_stops, reports)
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'demo_seeder.dart';

/// Ouvre la base SQLite, crée les tables et lance le jeu de données initial.
class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();

  static const _dbName = 'buswatch_campus.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      join(dir, _dbName),
      version: _dbVersion,
      onConfigure: (db) async {
        // Active les clés étrangères (désactivées par défaut dans SQLite)
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
        await DemoSeeder.seed(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE bus_lines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        color_hex TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE bus_stops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        line_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        stop_order INTEGER NOT NULL,
        mins_from_prev INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (line_id) REFERENCES bus_lines(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        line_id INTEGER NOT NULL,
        stop_id INTEGER NOT NULL,
        status TEXT NOT NULL,
        crowd_level INTEGER NOT NULL CHECK (crowd_level BETWEEN 1 AND 3),
        created_at TEXT NOT NULL,
        author_id TEXT NOT NULL,
        upvotes INTEGER NOT NULL DEFAULT 0,
        downvotes INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (line_id) REFERENCES bus_lines(id) ON DELETE CASCADE,
        FOREIGN KEY (stop_id) REFERENCES bus_stops(id) ON DELETE CASCADE
      )
    ''');

    // Un seul vote (+1 ou -1) par utilisateur et par signalement.
    await db.execute('''
      CREATE TABLE report_votes (
        report_id INTEGER NOT NULL,
        user_id TEXT NOT NULL,
        value INTEGER NOT NULL CHECK (value IN (-1, 1)),
        PRIMARY KEY (report_id, user_id),
        FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_reports_line_time ON reports(line_id, created_at)');
    await db.execute(
        'CREATE INDEX idx_stops_line_order ON bus_stops(line_id, stop_order)');
  }
}
