import 'package:intl/intl.dart' as intl;
import 'dao.dart';

/// Base repository for PennyTrack AI - abstracts database operations
abstract class AbstractPennyTrackRepository {
  final MyDatabase db;

  AbstractPennyTrackRepository({
    required this.db,
  });

  String toSqlSelect(dynamic id) {
    return tableName;
  }

  String get tableName => '';
  String get tableType => 'penny_track';
}

/// MyApp database instance wrapper
class MyAppDatabaseWrapper extends AbstractPennyTrackRepository {
  MyAppDatabaseWrapper({required super.db});

  /// Check if table exists
  Future<bool> tableExists(String tableName) async {
    final database = await MyDatabase.db;
    var result = await database.rawQuery(
      "SELECT count(*) FROM sqlite_master WHERE type='table' AND name=?",
      [tableName],
    );
    return (result.first.values.first as int) > 0;
  }

  /// Execute raw SQL
  Future<List<Map<String, Object?>>> executeRaw(String sql) async {
    final database = await MyDatabase.db;
    return await database.rawQuery(sql);
  }
}

/// Database utility functions for PennyTrack AI
class DBUtils {
  /// Get current timestamp as DateTime
  static DateTime now() => DateTime.now().toLocal();

  /// Format amount to 2 decimal places with INR symbol
  static String formatAmount(double amount) {
    try {
      return intl.NumberFormat.currency(
        locale: 'en_IN', 
        decimalDigits: 2,
        symbol: '₹',
      ).format(amount);
    } catch (_) {
      return '₹${amount.toStringAsFixed(2)}';
    }
  }

  /// Convert date to local for storage
  static DateTime asLocal(DateTime dt) => dt.toLocal();

  /// Extract day-month-year from datetime
  static String dateOnly(DateTime dt) {
    try {
      return intl.DateFormat('dd/MM/yyyy').format(dt);
    } catch (_) {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }

  /// Generate unique ID from datetime + random
  static String generateId() => '${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecondsSinceEpoch % 1000)}';
}
