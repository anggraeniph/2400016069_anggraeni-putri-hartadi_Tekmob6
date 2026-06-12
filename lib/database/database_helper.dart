// lib/database/database_helper.dart

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/report_model.dart';

class DatabaseHelper {
  static const _databaseName = 'field_report.db';
  static const _databaseVersion = 1;
  static const _tableName = 'reports';

  // Singleton pattern agar hanya ada satu instance database
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        title       TEXT    NOT NULL,
        description TEXT    NOT NULL,
        latitude    REAL    NOT NULL,
        longitude   REAL    NOT NULL,
        imagePath   TEXT,
        createdAt   TEXT    NOT NULL,
        status      TEXT    NOT NULL DEFAULT 'tertunda'
      )
    ''');
  }

  // ── CRUD Operations ──────────────────────────────────────────────────────────

  /// Insert laporan baru, return id row yang baru dibuat
  Future<int> insertReport(Report report) async {
    final db = await database;
    return await db.insert(
      _tableName,
      report.toMap()..remove('id'), // biar AUTOINCREMENT yang isi
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Ambil semua laporan, diurutkan dari yang terbaru
  Future<List<Report>> getAllReports() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      orderBy: 'id DESC',
    );
    return List.generate(maps.length, (i) => Report.fromMap(maps[i]));
  }

  /// Ambil laporan berdasarkan status
  Future<List<Report>> getReportsByStatus(String status) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'status = ?',
      whereArgs: [status],
      orderBy: 'id DESC',
    );
    return List.generate(maps.length, (i) => Report.fromMap(maps[i]));
  }

  /// Update status laporan (misal: 'tertunda' → 'sinkron')
  Future<int> updateStatus(int id, String status) async {
    final db = await database;
    return await db.update(
      _tableName,
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Hapus satu laporan
  Future<int> deleteReport(int id) async {
    final db = await database;
    return await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
