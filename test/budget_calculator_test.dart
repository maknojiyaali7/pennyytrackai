import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/features/budgets/domain/services/budget_calculator.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

TransactionEntity makeTransaction({
  required String id,
  required DateTime date,
  required double amount,
  String category = 'Food',
}) {
  return TransactionEntity(
    id: id,
    timestamp: date,
    amount: amount,
    categoryName: category,
    categoryId: 'category-$category',
  );
}

void main() {
  group('BudgetCalculator.spendingByCategoryForMonth', () {
    final selectedMonth = DateTime(2026, 12, 15);

    test('includes expenses from the selected month only', () {
      final totals = BudgetCalculator.spendingByCategoryForMonth(
        [
          makeTransaction(
            id: 'first-day',
            date: DateTime(2026, 12, 1),
            amount: -120,
          ),
          makeTransaction(
            id: 'same-category',
            date: DateTime(2026, 12, 9),
            amount: -80,
          ),
          makeTransaction(
            id: 'previous-month',
            date: DateTime(2026, 11, 30, 23, 59),
            amount: -500,
          ),
          makeTransaction(
            id: 'next-month',
            date: DateTime(2027, 1, 1),
            amount: -700,
          ),
        ],
        selectedMonth,
      );

      expect(totals, {'Food': 200});
    });

    test('does not count income as spending', () {
      final totals = BudgetCalculator.spendingByCategoryForMonth(
        [
          makeTransaction(
            id: 'salary',
            date: DateTime(2026, 12, 5),
            amount: 30000,
            category: 'Salary',
          ),
          makeTransaction(
            id: 'groceries',
            date: DateTime(2026, 12, 6),
            amount: -900,
            category: 'Groceries',
          ),
        ],
        selectedMonth,
      );

      expect(totals, {'Groceries': 900});
      expect(totals.containsKey('Salary'), isFalse);
    });

    test('returns an immutable empty map when there are no expenses', () {
      final totals = BudgetCalculator.spendingByCategoryForMonth(
        [
          makeTransaction(
            id: 'salary',
            date: DateTime(2026, 12, 5),
            amount: 10000,
          ),
        ],
        selectedMonth,
      );

      expect(totals, isEmpty);
      expect(() => totals['Food'] = 100, throwsUnsupportedError);
    });
  });
}
