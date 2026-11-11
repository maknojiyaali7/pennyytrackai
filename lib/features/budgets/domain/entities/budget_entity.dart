import 'package:pennyytrackai/core/constants/category_constants.dart' as cat;

/// Represents a budget (monthly spending limit)
class BudgetEntity {
  final String id;
  final String categoryId;
  final String categoryName;
  final DateTime startPeriod;
  final DateTime endPeriod;
  
  /// Budget target for the period
  final double targetAmount;
  
  /// Actual spending/earning achieved
  final double actualAmount;
  
  /// Utilization percentage (0-100%)
  final double utilizationPercentage;
  
  /// Status of budget tracking
  final BudgetStatus status;

  const BudgetEntity({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.startPeriod,
    required this.endPeriod,
    required this.targetAmount,
    required this.actualAmount,
    required this.utilizationPercentage,
    this.status = BudgetStatus.active,
  });

  /// Create budget from category with default period values
  factory BudgetEntity.fromCategory({
    required String categoryId,
    required String categoryName,
    DateTime? currentDate,
  }) {
    final now = currentDate ?? DateTime.now();
    final startPeriod = DateTime(now.year, now.month, 1);
    final endPeriod = DateTime(now.year, now.month + 1, 0);

    // Get recommended budget based on category type
    final target = cat.BudgetGuidelines.defaultExpenseAllocations[categoryName] ?? 1000.0;

    return BudgetEntity(
      id: '$categoryId${startPeriod.millisecondsSinceEpoch}',
      categoryId: categoryId,
      categoryName: categoryName,
      startPeriod: startPeriod,
      endPeriod: endPeriod,
      targetAmount: target,
      actualAmount: 0.0,
      utilizationPercentage: 0.0,
    );
  }

  /// Calculate utilization percentage
  double getCalculatedUtilization(double currentAmount) {
    if (targetAmount == 0) return 0;
    return ((currentAmount / targetAmount) * 100).clamp(0, 100);
  }

  /// Determine budget status based on utilization
  BudgetStatus determineStatus(double amount) {
    final util = getCalculatedUtilization(amount);
    if (util >= 100) return BudgetStatus.exceeded;
    if (util >= 75) return BudgetStatus.warning;
    if (util >= 50) return BudgetStatus.active;
    return BudgetStatus.pending;
  }

  @override
  String toString() {
    return '$categoryName - ₹${actualAmount.toStringAsFixed(2)}/₹${targetAmount.toStringAsFixed(2)} (${utilizationPercentage.toStringAsFixed(0)}%)';
  }
}

/// Budget tracking statuses
enum BudgetStatus {
  pending,       // No transactions yet
  active,        // Within budget (<75%)
  warning,       // Approaching budget (75-99%)
  exceeded,      // Over budget (100%+)
}
