import '../entities/savings_deposit_entity.dart';

class SavingsCalculator {
  const SavingsCalculator._();

  /// Estimates completion from the average deposit per active calendar month.
  /// Returns null until at least one real deposit establishes a saving rate.
  static DateTime? projectedCompletionDate({
    required double currentAmount,
    required double targetAmount,
    required Iterable<SavingsDepositEntity> deposits,
    DateTime? asOf,
  }) {
    if (!currentAmount.isFinite ||
        !targetAmount.isFinite ||
        targetAmount <= currentAmount) {
      return null;
    }

    final validDeposits = deposits
        .where((deposit) => deposit.amount.isFinite && deposit.amount > 0)
        .toList();
    if (validDeposits.isEmpty) return null;

    final now = asOf ?? DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final firstDeposit = validDeposits
        .map((deposit) => deposit.date.toLocal())
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final firstMonth = DateTime(firstDeposit.year, firstDeposit.month);
    final elapsedMonths =
        (currentMonth.year - firstMonth.year) * 12 +
        currentMonth.month -
        firstMonth.month +
        1;
    if (elapsedMonths <= 0) return null;

    final totalDeposited = validDeposits.fold<double>(
      0,
      (total, deposit) => total + deposit.amount,
    );
    final averageMonthlyDeposit = totalDeposited / elapsedMonths;
    if (averageMonthlyDeposit <= 0) return null;

    final remaining = targetAmount - currentAmount;
    final monthsNeeded = (remaining / averageMonthlyDeposit).ceil();
    return DateTime(now.year, now.month + monthsNeeded, 1);
  }
}
