import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/data/dao.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('Database Initialization & Reliability', () {
    late Database db;

    Future<void> createAllTables(Database database) async {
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
      ];

      for (final stmt in statements) {
        await database.execute(stmt);
      }
    }

    setUp(() async {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: MyDatabase.schemaVersion,
        onCreate: (database, version) async {
          await createAllTables(database);
        },
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('Fresh database table availability', () async {
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table'",
      );
      final tableNames = tables.map((t) => t['name'] as String).toSet();

      expect(tableNames, containsAll([
        'categories',
        'budgets',
        'transactions',
        'savings_goals',
        'savings_deposits',
        'receipts',
        'debts',
        'debt_repayments',
        'app_settings',
      ]));
    });

    test('Schema version 3 column availability (goal_uid and ai_insight)', () async {
      final savingsCols = await db.rawQuery('PRAGMA table_info(savings_goals)');
      final savingsColNames = savingsCols.map((c) => c['name'] as String).toList();
      expect(savingsColNames, contains('goal_uid'));

      final txCols = await db.rawQuery('PRAGMA table_info(transactions)');
      final txColNames = txCols.map((c) => c['name'] as String).toList();
      expect(txColNames, contains('ai_insight'));
    });

    test('Foreign key cascade deletion for debt repayments', () async {
      await db.execute('PRAGMA foreign_keys = ON');

      await db.insert('debts', {
        'id': 'debt-test-1',
        'friend_name': 'Rahul',
        'amount': 5000.0,
        'description': 'Loan',
        'date': DateTime.now().toIso8601String(),
        'is_settled': 0,
        'type': 'lent',
      });

      await db.insert('debt_repayments', {
        'id': 'rep-1',
        'debt_id': 'debt-test-1',
        'amount': 2000.0,
        'date': DateTime.now().toIso8601String(),
        'note': 'Part 1',
      });

      final before = await db.query('debt_repayments');
      expect(before, hasLength(1));

      await db.delete('debts', where: 'id = ?', whereArgs: ['debt-test-1']);

      final after = await db.query('debt_repayments');
      expect(after, isEmpty);
    });

    test('App settings key-value persistence', () async {
      await db.insert('app_settings', {
        'key': 'test_setting',
        'value': 'enabled',
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      final res = await db.query('app_settings', where: 'key = ?', whereArgs: ['test_setting']);
      expect(res.first['value'], 'enabled');

      await db.insert('app_settings', {
        'key': 'test_setting',
        'value': 'disabled',
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      final res2 = await db.query('app_settings', where: 'key = ?', whereArgs: ['test_setting']);
      expect(res2.first['value'], 'disabled');
    });
  });
}
