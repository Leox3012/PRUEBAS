import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/entry.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  static Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'health_diary.db');

    debugPrint('📂 DB path: $path');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            habitType TEXT NOT NULL,
            completed INTEGER NOT NULL,
            date INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  // Insert
  Future<int> insertEntry(Entry entry) async {
    final dbClient = await db;
    return await dbClient.insert('entries', entry.toMap());
  }

  // Get all entries (opcional)
  Future<List<Entry>> getEntries() async {
    final dbClient = await db;
    final maps = await dbClient.query('entries', orderBy: 'date DESC, id DESC');
    return maps.map((m) => Entry.fromMap(m)).toList();
  }

  // Get entries for a specific date (date normalized at midnight)
  Future<List<Entry>> getEntriesByDate(int dayMidnightMs) async {
    final dbClient = await db;
    final maps = await dbClient.query(
      'entries',
      where: 'date = ?',
      whereArgs: [dayMidnightMs],
      orderBy: 'id DESC',
    );
    return maps.map((m) => Entry.fromMap(m)).toList();
  }

  // Update
  Future<int> updateEntry(Entry entry) async {
    final dbClient = await db;
    return await dbClient.update(
      'entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  // Delete
  Future<int> deleteEntry(int id) async {
    final dbClient = await db;
    return await dbClient.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  // Toggle completed quickly
  Future<int> toggleCompleted(int id, bool completed) async {
    final dbClient = await db;
    return await dbClient.update('entries', {'completed': completed ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  // Weekly summary: devuelve mapa dateMillis => cantidad completadas en ese día
  Future<Map<int, int>> getWeeklySummary({required int fromMidnightMs, required int toMidnightMs}) async {
    final dbClient = await db;
    final result = await dbClient.rawQuery('''
      SELECT date, SUM(completed) as completedCount
      FROM entries
      WHERE date BETWEEN ? AND ?
      GROUP BY date
      ORDER BY date ASC
    ''', [fromMidnightMs, toMidnightMs]);

    final Map<int, int> map = {};
    for (final row in result) {
      final date = row['date'] as int;
      final cnt = (row['completedCount'] as int?) ?? 0;
      map[date] = cnt;
    }
    return map;
  }

  // Streak: cantidad de días consecutivos (hacia atrás desde hoy) con al menos 1 completed==1
  Future<int> getStreak() async {
    final dbClient = await db;
    // Obtener fechas únicas donde existió al menos 1 completed=1
    final rows = await dbClient.rawQuery('''
      SELECT DISTINCT date FROM entries WHERE completed = 1 ORDER BY date DESC
    ''');

    if (rows.isEmpty) return 0;

    // Convert rows to List<int> de fechas (ms)
    final dates = rows.map((r) => r['date'] as int).toList();

    // Normalizar: comparar día a día comenzando desde hoy
    int streak = 0;
    DateTime today = DateTime.now();
    DateTime cursor = DateTime(today.year, today.month, today.day);
    final Set<int> completedDates = dates.toSet();

    while (true) {
      final millis = cursor.millisecondsSinceEpoch;
      if (completedDates.contains(millis)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}