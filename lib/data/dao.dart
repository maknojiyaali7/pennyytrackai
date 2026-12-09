import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// PennyTrack AI Database - Procedural Schema Implementation
class MyDatabase {
  static const String dbName = 'pennyytrackai.db';
  static const int schemaVersion = 3;
  static Database? _database;
  static Future<Database>? _initializing;

  /// Initialize the database and repair any missing schema objects.
  ///
  /// Some earlier app builds may have left a database file with user_version
  /// already set but without all expected tables. SQLite will not call
  /// onCreate/onUpgrade for that state, so we also run the idempotent schema
  /// check after openDatabase. CREATE TABLE IF NOT EXISTS preserves existing
  /// rows and does not replace existing tables.
  static Future<Database> init() async {
    final current = _database;
    if (current != null) return current;

    final pending = _initializing;
    if (pending != null) return pending;

    final initialization = _openAndPrepare().then((database) {
      _database = database;
      return database;
    });
    _initializing = initialization;
    try {
      return await initialization;
    } finally {
      if (identical(_initializing, initialization)) {
        _initializing = null;
      }
    }
  }

  static Future<Database> _openAndPrepare() async {
    final dirs = await getApplicationDocumentsDirectory();
    final dbPath = '${dirs.path}/$dbName';

    final database = await openDatabase(
      dbPath,
      version: schemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    try {
      await _ensureSchema(database);
      return database;
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  /// Create each table separately so one multi-statement SQL call cannot
  /// prevent later tables from being created.
  static Future<void> _createTables(Database database) async {
    final statements = <String>[
      '''CREATE TABLE IF NOT EXISTS categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        name TEXT NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
        is_system_category INTEGER NOT NULL DEFAULT 0
      )''',
      '''CREATE TABLE IF NOT EXISTS budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        category_id TEXT NOT NULL,
        category_name TEXT NOT NULL,
        start_period TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
        end_period TIMESTAMP NOT NULL,
        target_amount REAL NOT NULL DEFAULT 0.0,
        actual_amount REAL DEFAULT 0.0,
        utilization_percentage INTEGER DEFAULT 0,
        status TEXT DEFAULT 'active'
      )''',
      '''CREATE TABLE IF NOT EXISTS transactions (
        id TEXT PRIMARY KEY,
        timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
        amount REAL NOT NULL,
        category_name TEXT NOT NULL,
        category_id TEXT NOT NULL,
        notes TEXT DEFAULT '',
        payment_method TEXT NOT NULL,
        location TEXT DEFAULT '',
        status TEXT DEFAULT 'completed',
        receipt_path TEXT,
        ai_insight TEXT
      )''',
      '''CREATE TABLE IF NOT EXISTS savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        goal_uid TEXT,
        category_id TEXT NOT NULL,
        category_name TEXT NOT NULL,
        current_amount REAL DEFAULT 0.0 NOT NULL,
        target_amount REAL DEFAULT 0.0 NOT NULL,
        target_allocation_percentage REAL DEFAULT 5.0,
        projected_completion_date TIMESTAMP,
        status TEXT DEFAULT 'active'
      )''',
      '''CREATE TABLE IF NOT EXISTS savings_deposits (
        id TEXT PRIMARY KEY NOT NULL,
        goal_id TEXT NOT NULL,
        amount REAL NOT NULL,
        date TIMESTAMP NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )''',
      '''CREATE TABLE IF NOT EXISTS receipts (
        id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        image_filename TEXT NOT NULL,
        image_path TEXT,
        image_mime_type TEXT,
        parsed_data TEXT,
        parsing_confidence REAL DEFAULT 1.0,
        status TEXT DEFAULT 'pending'
      )''',
      '''CREATE TABLE IF NOT EXISTS debts (
        id TEXT PRIMARY KEY NOT NULL,
        friend_name TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        date TIMESTAMP NOT NULL,
        is_settled INTEGER NOT NULL DEFAULT 0,
        type TEXT NOT NULL
      )''',
      '''CREATE TABLE IF NOT EXISTS debt_repayments (
        id TEXT PRIMARY KEY NOT NULL,
        debt_id TEXT NOT NULL,
        amount REAL NOT NULL,
        date TIMESTAMP NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE
      )''',
      '''CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''',
      'CREATE INDEX IF NOT EXISTS idx_budgets_period_category ON budgets(start_period, end_period, category_name)',
      'CREATE INDEX IF NOT EXISTS idx_savings_deposits_goal_date ON savings_deposits(goal_id, date)',
      'CREATE INDEX IF NOT EXISTS idx_debt_repayments_debt_date ON debt_repayments(debt_id, date)',
    ];

    for (final statement in statements) {
      await database.execute(statement);
    }
  }

  /// Add columns introduced after the initial schema without dropping data.
  static Future<void> _ensureSchema(Database database) async {
    await _createTables(database);

    final savingsColumns = await database.rawQuery(
      'PRAGMA table_info(savings_goals)',
    );
    final hasGoalUid = savingsColumns.any(
      (column) => column['name'] == 'goal_uid',
    );
    if (!hasGoalUid) {
      await database.execute(
        'ALTER TABLE savings_goals ADD COLUMN goal_uid TEXT',
      );
    }
    await database.execute(
      "UPDATE savings_goals SET goal_uid = 'legacy-' || id "
      "WHERE goal_uid IS NULL OR goal_uid = ''",
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_savings_goals_goal_uid '
      'ON savings_goals(goal_uid)',
    );

    final transactionColumns = await database.rawQuery(
      'PRAGMA table_info(transactions)',
    );
    final hasAiInsight = transactionColumns.any(
      (column) => column['name'] == 'ai_insight',
    );
    if (!hasAiInsight) {
      await database.execute(
        'ALTER TABLE transactions ADD COLUMN ai_insight TEXT',
      );
    }
  }

  static Future<void> _onCreate(Database database, int version) async {
    await _ensureSchema(database);
  }

  static Future<void> _onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    await _ensureSchema(database);
  }

  static Future<Database> get db async => init();

  static Future<int> insert(String tableName, Map<String, dynamic> data) async {
    final database = await db;
    return database.insert(
      tableName,
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Map<String, dynamic>>> select(
    String tableName, {
    Map<String, dynamic>? where,
  }) async {
    final database = await db;
    if (where != null && where.isNotEmpty) {
      final whereClause = where.keys.map((key) => '$key = ?').join(' AND ');
      return database.query(
        tableName,
        where: whereClause,
        whereArgs: where.values.toList(),
      );
    }
    return database.query(tableName);
  }

  static Future<int> update(
    String tableName,
    dynamic id,
    Map<String, dynamic> data,
  ) async {
    final database = await db;
    return database.update(tableName, data, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> delete(String tableName, dynamic id) async {
    final database = await db;
    await database.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> setSetting(String key, String value) async {
    final database = await db;
    await database.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<String?> getSetting(String key) async {
    final database = await db;
    final results = await database.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    return results.isEmpty ? null : results.first['value']?.toString();
  }

  static bool get isInitialized => _database != null;
}

class DaoHelper {
  Future<dynamic> insert(
    String table,
    Map<String, dynamic> values, {
    bool autoIncrementId = true,
  }) async {
    return MyDatabase.insert(table, values);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> values, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final database = await MyDatabase.db;
    return database.update(table, values, where: '$where = ?', whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> selectAll(String table) async {
    return MyDatabase.select(table);
  }

  Future<int> delete(
    String table, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final database = await MyDatabase.db;
    return database.delete(table, where: '$where = ?', whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> executeQuery(
    String sql, {
    bool autoIncrementId = false,
  }) async {
    final database = await MyDatabase.db;
    return database.rawQuery(sql);
  }

  Future<List<Map<String, dynamic>>> rawQuery(
    String sql, [
    List<dynamic>? arguments,
  ]) async {
    final database = await MyDatabase.db;
    return database.rawQuery(sql, arguments);
  }

  Future<dynamic> transaction(
    Function action, {
    bool isQuery = false,
  }) async {
    final database = await MyDatabase.db;
    return database.transaction((txn) async => action(txn));
  }
}
