import '../features/budgets/domain/entities/budget_entity.dart';
import '../features/transactions/domain/entities/transaction_entity.dart';
import 'dao.dart';

/// Persistence contract for monthly category budgets.
abstract interface class BudgetStore {
  Future<Map<String, double>> loadForMonth(DateTime month);

  Future<void> saveForMonth({
    required String categoryName,
    required double targetAmount,
    required DateTime month,
  });

  Future<void> deleteForMonth({
    required String categoryName,
    required DateTime month,
  });
}

/// SQLite-backed storage for category budget limits.
class BudgetRepository implements BudgetStore {
  const BudgetRepository();

  DateTime _monthStart(DateTime month) => DateTime(month.year, month.month);

  DateTime _monthEnd(DateTime month) =>
      DateTime(month.year, month.month + 1, 0);

  @override
  Future<Map<String, double>> loadForMonth(DateTime month) async {
    final database = await MyDatabase.db;
    final rows = await database.query(
      'budgets',
      columns: ['category_name', 'target_amount'],
      where: 'start_period = ? AND end_period = ?',
      whereArgs: [
        _monthStart(month).toIso8601String(),
        _monthEnd(month).toIso8601String(),
      ],
      orderBy: 'category_name COLLATE NOCASE',
    );

    return Map.unmodifiable({
      for (final row in rows)
        row['category_name'] as String:
            (row['target_amount'] as num).toDouble(),
    });
  }

  @override
  Future<void> saveForMonth({
    required String categoryName,
    required double targetAmount,
    required DateTime month,
  }) async {
    if (categoryName.trim().isEmpty) {
      throw ArgumentError.value(categoryName, 'categoryName');
    }
    if (!targetAmount.isFinite || targetAmount <= 0) {
      throw ArgumentError.value(targetAmount, 'targetAmount');
    }

    final database = await MyDatabase.db;
    final start = _monthStart(month).toIso8601String();
    final end = _monthEnd(month).toIso8601String();

    await database.transaction((txn) async {
      final existing = await txn.query(
        'budgets',
        columns: ['id'],
        where: 'category_name = ? AND start_period = ? AND end_period = ?',
        whereArgs: [categoryName, start, end],
        orderBy: 'id ASC',
      );

      if (existing.isEmpty) {
        await txn.insert('budgets', {
          'category_id': categoryIdForCategory(categoryName),
          'category_name': categoryName,
          'start_period': start,
          'end_period': end,
          'target_amount': targetAmount,
          'actual_amount': 0.0,
          'utilization_percentage': 0,
          'status': 'active',
        });
        return;
      }

      final id = existing.first['id'];
      await txn.update(
        'budgets',
        {'target_amount': targetAmount},
        where: 'id = ?',
        whereArgs: [id],
      );

      // Clean up any duplicate rows left by older app versions.
      if (existing.length > 1) {
        final duplicateIds = existing.skip(1).map((row) => row['id']).toList();
        final placeholders = List.filled(duplicateIds.length, '?').join(',');
        await txn.delete(
          'budgets',
          where: 'id IN ($placeholders)',
          whereArgs: duplicateIds,
        );
      }
    });
  }

  @override
  Future<void> deleteForMonth({
    required String categoryName,
    required DateTime month,
  }) async {
    final database = await MyDatabase.db;
    await database.delete(
      'budgets',
      where: 'category_name = ? AND start_period = ? AND end_period = ?',
      whereArgs: [
        categoryName,
        _monthStart(month).toIso8601String(),
        _monthEnd(month).toIso8601String(),
      ],
    );
  }
}
