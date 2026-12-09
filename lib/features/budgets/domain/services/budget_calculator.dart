import '../../../transactions/domain/entities/transaction_entity.dart';

/// Calculates expense totals for one calendar month, grouped by category.
class BudgetCalculator {
  const BudgetCalculator._();

  static Map<String, double> spendingByCategoryForMonth(
    Iterable<TransactionEntity> transactions,
    DateTime month,
  ) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final totals = <String, double>{};

    for (final transaction in transactions) {
      final date = transaction.createdAt.toLocal();
      final isInMonth = !date.isBefore(start) && date.isBefore(end);
      if (!transaction.isExpense || !isInMonth) continue;

      totals.update(
        transaction.categoryName,
        (current) => current + transaction.amount.abs(),
        ifAbsent: () => transaction.amount.abs(),
      );
    }

    return Map.unmodifiable(totals);
  }
}
