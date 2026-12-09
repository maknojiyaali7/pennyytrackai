import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/budgets_state.dart';
import 'package:pennyytrackai/data/budget_repository.dart';

class FakeBudgetStore implements BudgetStore {
  final Map<String, double> values = {};
  bool failWrites = false;

  @override
  Future<Map<String, double>> loadForMonth(DateTime month) async =>
      Map<String, double>.from(values);

  @override
  Future<void> saveForMonth({
    required String categoryName,
    required double targetAmount,
    required DateTime month,
  }) async {
    if (failWrites) throw StateError('write failed');
    values[categoryName] = targetAmount;
  }

  @override
  Future<void> deleteForMonth({
    required String categoryName,
    required DateTime month,
  }) async {
    if (failWrites) throw StateError('delete failed');
    values.remove(categoryName);
  }
}

void main() {
  group('BudgetsState persistence', () {
    test('loads saved category limits during initialization', () async {
      final store = FakeBudgetStore()..values['Food'] = 5000;
      final state = BudgetsState(
        repository: store,
        month: DateTime(2026, 12),
      );

      await state.ready;

      expect(state.value, {'Food': 5000});
      expect(state.isLoading, isFalse);
      state.dispose();
    });

    test('persists a new category budget before updating state', () async {
      final store = FakeBudgetStore();
      final state = BudgetsState(repository: store, month: DateTime(2026, 12));
      await state.ready;

      await state.addCategoryBudget('Travel', 8000);

      expect(store.values['Travel'], 8000);
      expect(state.getCategoryTarget('Travel'), 8000);
      state.dispose();
    });

    test('updates and deletes an existing category budget', () async {
      final store = FakeBudgetStore()..values['Food'] = 5000;
      final state = BudgetsState(repository: store, month: DateTime(2026, 12));
      await state.ready;

      await state.setCategoryBudget('Food', 6500);
      expect(state.getCategoryTarget('Food'), 6500);

      await state.deleteCategoryBudget('Food');
      expect(store.values.containsKey('Food'), isFalse);
      expect(state.value.containsKey('Food'), isFalse);
      state.dispose();
    });

    test('does not update in-memory state when persistence fails', () async {
      final store = FakeBudgetStore()..failWrites = true;
      final state = BudgetsState(repository: store, month: DateTime(2026, 12));
      await state.ready;

      await expectLater(
        state.addCategoryBudget('Food', 5000),
        throwsA(isA<StateError>()),
      );

      expect(state.value, isEmpty);
      state.dispose();
    });

    test('rejects zero and negative budget amounts', () async {
      final state = BudgetsState(
        repository: FakeBudgetStore(),
        month: DateTime(2026, 12),
      );
      await state.ready;

      await expectLater(
        state.addCategoryBudget('Food', 0),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        state.addCategoryBudget('Food', -10),
        throwsA(isA<ArgumentError>()),
      );
      state.dispose();
    });
  });
}
