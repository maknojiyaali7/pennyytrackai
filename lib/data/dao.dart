import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// PennyTrack AI Database - Procedural Schema Implementation
class MyDatabase {
  static const String dbName = 'pennyytrackai.db';
  static Database? _database;

  /// Initialize the database and create tables
  static Future<Database> init() async {
    if (_database != null) return _database!;
    
    final dirs = await getApplicationDocumentsDirectory();
    final dbPath = '${dirs.path}/$dbName';
    
    _database = await openDatabase(
      dbPath,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    // Guarantee app_settings table exists even if db was created previously
    try {
      await _database!.execute('''
        CREATE TABLE IF NOT EXISTS app_settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        );
      ''');
    } catch (e) {
      debugPrint('Error creating app_settings table: $e');
    }
    
    return _database!;
  }

  /// Callback when tables are first created
  static Future<void> _onCreate(Database database, int version) async {
    await database.execute('''
        CREATE TABLE IF NOT EXISTS categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
          name TEXT NOT NULL,
          created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
          is_system_category INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE IF NOT EXISTS budgets (
          id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
          category_id TEXT NOT NULL,
          category_name TEXT NOT NULL,
          start_period TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
          end_period TIMESTAMP NOT NULL,
          target_amount REAL NOT NULL DEFAULT 0.0,
          actual_amount REAL DEFAULT 0.0,
          utilization_percentage INTEGER DEFAULT 0,
          status TEXT DEFAULT 'active'
        );

        CREATE TABLE IF NOT EXISTS transactions (
          id TEXT PRIMARY KEY,
          timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
          amount REAL NOT NULL,
          category_name TEXT NOT NULL,
          category_id TEXT NOT NULL,
          notes TEXT DEFAULT '',
          payment_method TEXT NOT NULL,
          location TEXT DEFAULT '',
          status TEXT DEFAULT 'completed',
          receipt_path TEXT
        );

        CREATE TABLE IF NOT EXISTS savings_goals (
          id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
          category_id TEXT NOT NULL,
          category_name TEXT NOT NULL,
          current_amount REAL DEFAULT 0.0 NOT NULL,
          target_amount REAL DEFAULT 0.0 NOT NULL,
          target_allocation_percentage REAL DEFAULT 5.0,
          projected_completion_date TIMESTAMP,
          status TEXT DEFAULT 'active'
        );

        CREATE TABLE IF NOT EXISTS receipts (
          id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
          image_filename TEXT NOT NULL,
          image_path TEXT,
          image_mime_type TEXT,
          parsed_data TEXT,
          parsing_confidence REAL DEFAULT 1.0,
          status TEXT DEFAULT 'pending'
        );

        CREATE TABLE IF NOT EXISTS app_settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        );
    ''');
  }

  static void _onUpgrade(Database database, int oldVersion, int newVersion) async {}

  static Future<Database> get db async {
    return await init();
  }

  static Future<int> insert(String tableName, Map<String, dynamic> data) async {
    final database = await db;
    return await database.insert(tableName, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Map<String, dynamic>>> select(String tableName, {Map<String, dynamic>? where}) async {
    final database = await db;
    if (where != null && where.isNotEmpty) {
      final whereClause = where.keys.map((k) => '$k = ?').join(' AND ');
      final whereArgs = where.values.toList();
      return await database.query(tableName, where: whereClause, whereArgs: whereArgs);
    }
    return await database.query(tableName);
  }

  static Future<int> update(String tableName, dynamic id, Map<String, dynamic> data) async {
    final database = await db;
    return await database.update(tableName, data, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> delete(String tableName, dynamic id) async {
    final database = await db;
    await database.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> setSetting(String key, String value) async {
    try {
      final database = await db;
      await database.insert(
        'app_settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      debugPrint('Setting saved: $key = $value');
    } catch (e) {
      debugPrint('Error in setSetting: $e');
    }
  }

  static Future<String?> getSetting(String key) async {
    try {
      final database = await db;
      final results = await database.query('app_settings', where: 'key = ?', whereArgs: [key]);
      if (results.isNotEmpty) {
        final val = results.first['value']?.toString();
        debugPrint('Setting loaded: $key = $val');
        return val;
      }
    } catch (e) {
      debugPrint('Error in getSetting: $e');
    }
    return null;
  }

  static bool get isInitialized => _database != null;
}

class DaoHelper {
  Future<dynamic> insert(String table, Map<String, dynamic> values, {bool autoIncrementId = true}) async {
    return await MyDatabase.insert(table, values);
  }

  Future<int> update(String table, Map<String, dynamic> values, {required String where, required List<dynamic> whereArgs}) async {
    final database = await MyDatabase.db;
    return await database.update(table, values, where: '$where = ?', whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> selectAll(String table) async {
    return await MyDatabase.select(table);
  }

  Future<int> delete(String table, {required String where, required List<dynamic> whereArgs}) async {
    final database = await MyDatabase.db;
    return await database.delete(table, where: '$where = ?', whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> executeQuery(String sql, {bool autoIncrementId = false}) async {
    final database = await MyDatabase.db;
    return await database.rawQuery(sql);
  }

  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<dynamic>? arguments]) async {
    final database = await MyDatabase.db;
    return await database.rawQuery(sql, arguments);
  }

  Future<dynamic> transaction(Function action, {bool isQuery = false}) async {
    final database = await MyDatabase.db;
    return await database.transaction((txn) async => action(txn));
  }
}
