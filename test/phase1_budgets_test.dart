import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/budgets_state.dart';
import 'package:pennyytrackai/data/budget_repository.dart';
import 'package:pennyytrackai/features/budgets/domain/services/budget_calculator.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

class InMemoryBudgetStore implements BudgetStore {
  final Map<String, double> _storage = {};
  bool failWrites = false;

  @override
  Future<Map<String, double>> loadForMonth(DateTime month) async {
    return Map.unmodifiable(_storage);
  }

  @override
  Future<void> saveForMonth({
    required String categoryName,
    required double targetAmount,
    required DateTime month,
  }) async {
    if (failWrites) throw StateError('DB Save Failed');
    _storage[categoryName] = targetAmount;
  }

  @override
  Future<void> deleteForMonth({
    required String categoryName,
    required DateTime month,
  }) async {
    if (failWrites) throw StateError('DB Delete Failed');
    _storage.remove(categoryName);
  }
}

void main() {
  group('Phase 1 - Monthly Budget Management Scenarios', () {
    late InMemoryBudgetStore store;
    late BudgetsState state;
    final testMonth = DateTime(2026, 12);

    setUp(() async {
      store = InMemoryBudgetStore();
      state = BudgetsState(repository: store, month: testMonth);
      await state.ready;
    });

    tearDown(() {
      state.dispose();
    });

    test('A. Create monthly budgets & C. Verify calculations (Total ₹10,000)', () async {
      await state.addCategoryBudget('Groceries', 5000.0);
      await state.addCategoryBudget('Transport', 2000.0);
      await state.addCategoryBudget('Shopping', 3000.0);

      expect(state.getCategoryTarget('Groceries'), 5000.0);
      expect(state.getCategoryTarget('Transport'), 2000.0);
      expect(state.getCategoryTarget('Shopping'), 3000.0);

      expect(state.totalMonthlyBudget, 10000.0);
    });

    test('B & C. Add expenses & calculate total spending (₹3,000) and remaining (₹7,000)', () async {
      await state.addCategoryBudget('Groceries', 5000.0);
      await state.addCategoryBudget('Transport', 2000.0);
      await state.addCategoryBudget('Shopping', 3000.0);

      final transactions = [
        TransactionEntity(
          id: 'tx-1',
          timestamp: DateTime(2026, 12, 5),
          amount: -1000.0,
          categoryName: 'Groceries',
          categoryId: categoryIdForCategory('Groceries'),
        ),
        TransactionEntity(
          id: 'tx-2',
          timestamp: DateTime(2026, 12, 7),
          amount: -500.0,
          categoryName: 'Transport',
          categoryId: categoryIdForCategory('Transport'),
        ),
        TransactionEntity(
          id: 'tx-3',
          timestamp: DateTime(2026, 12, 8),
          amount: -1500.0,
          categoryName: 'Shopping',
          categoryId: categoryIdForCategory('Shopping'),
        ),
      ];

      final spendingMap = BudgetCalculator.spendingByCategoryForMonth(
        transactions,
        testMonth,
      );

      final totalSpent = spendingMap.values.fold<double>(0.0, (s, e) => s + e);
      final remaining = state.totalMonthlyBudget - totalSpent;

      expect(totalSpent, 3000.0);
      expect(remaining, 7000.0);
      expect(spendingMap['Groceries'], 1000.0);
      expect(spendingMap['Transport'], 500.0);
      expect(spendingMap['Shopping'], 1500.0);
    });

    test('D. Monthly filtering: prev, current, next month expenses - only current counted', () async {
      final transactions = [
        TransactionEntity(
          id: 'tx-prev',
          timestamp: DateTime(2026, 11, 30, 23, 59),
          amount: -2000.0,
          categoryName: 'Groceries',
          categoryId: categoryIdForCategory('Groceries'),
        ),
        TransactionEntity(
          id: 'tx-curr',
          timestamp: DateTime(2026, 12, 15, 12, 0),
          amount: -1000.0,
          categoryName: 'Groceries',
          categoryId: categoryIdForCategory('Groceries'),
        ),
        TransactionEntity(
          id: 'tx-next',
          timestamp: DateTime(2027, 1, 1, 0, 0),
          amount: -3000.0,
          categoryName: 'Groceries',
          categoryId: categoryIdForCategory('Groceries'),
        ),
      ];

      final spendingMap = BudgetCalculator.spendingByCategoryForMonth(
        transactions,
        testMonth,
      );

      expect(spendingMap['Groceries'], 1000.0);
    });

    test('E. Budget overrun: Groceries spent ₹6,000 on ₹5,000 budget gives 120% utilization', () async {
      await state.addCategoryBudget('Groceries', 5000.0);

      final transactions = [
        TransactionEntity(
          id: 'tx-over',
          timestamp: DateTime(2026, 12, 10),
          amount: -6000.0,
          categoryName: 'Groceries',
          categoryId: categoryIdForCategory('Groceries'),
        ),
      ];

      final spendingMap = BudgetCalculator.spendingByCategoryForMonth(
        transactions,
        testMonth,
      );
      final spent = spendingMap['Groceries'] ?? 0.0;
      final target = state.getCategoryTarget('Groceries');
      final utilization = (spent / target) * 100;

      expect(spent, 6000.0);
      expect(utilization, 120.0);
    });

    test('F. Unbudgeted categories: category without budget has 0.0 target, no fake limit', () async {
      final target = state.getCategoryTarget('Entertainment');
      expect(target, 0.0);
      expect(state.value.containsKey('Entertainment'), isFalse);
    });

    test('G & H. Persistence & CRUD: limits persist across restarts', () async {
      await state.addCategoryBudget('Health', 4000.0);
      await state.setCategoryBudget('Health', 4500.0);

      final restarted = BudgetsState(repository: store, month: testMonth);
      await restarted.ready;
      expect(restarted.getCategoryTarget('Health'), 4500.0);

      await restarted.deleteCategoryBudget('Health');
      expect(restarted.getCategoryTarget('Health'), 0.0);

      final restarted2 = BudgetsState(repository: store, month: testMonth);
      await restarted2.ready;
      expect(restarted2.getCategoryTarget('Health'), 0.0);
      restarted.dispose();
      restarted2.dispose();
    });
  });
}
