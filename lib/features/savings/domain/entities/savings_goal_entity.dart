import 'package:pennyytrackai/core/constants/category_constants.dart' as cat;

/// Represents a savings goal with target amount and timeline
class SavingsGoalEntity {
  final String id;
  final String categoryId;
  final String categoryName;
  
  /// Current accumulated savings for this goal
  final double currentAmount;
  
  /// Target amount to save
  final double targetAmount;
  
  /// Percentage of income allocated to this goal (0-100)
  final double targetAllocationPercentage;
  
  /// Projected completion date based on current rate of saving
  final DateTime? projectedCompletionDate;
  
  /// Status of the savings goal
  final SavingsGoalStatus status;

  const SavingsGoalEntity({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.currentAmount,
    required this.targetAmount,
    this.targetAllocationPercentage = 5.0,
    this.projectedCompletionDate,
    this.status = SavingsGoalStatus.active,
  });

  /// Create savings goal from category with defaults
  factory SavingsGoalEntity.fromCategory({
    required String categoryId,
    required String categoryName,
    double currentAmount = 0.0,
    DateTime? currentDate,
  }) {
    final now = currentDate ?? DateTime.now();
    final targetAlloc = cat.SavingsGuidelines.defaultIncomeAllocations[categoryName] ?? 5.0;
    final targetAmt = 50000.0;

    final monthlyContribution =
        defaultIncomeMonthlyEstimate * (targetAlloc / 100);
    final remainingAmount = (targetAmt - currentAmount).clamp(0.0, targetAmt);
    final projectionMonths = monthlyContribution > 0 && remainingAmount > 0
        ? (remainingAmount / monthlyContribution).ceil()
        : 0;

    return SavingsGoalEntity(
      id: '$categoryId${now.millisecondsSinceEpoch}',
      categoryId: categoryId,
      categoryName: categoryName,
      currentAmount: currentAmount,
      targetAmount: targetAmt,
      targetAllocationPercentage: targetAlloc,
      projectedCompletionDate: remainingAmount == 0
          ? now
          : projectionMonths > 0
              ? DateTime(now.year, now.month + projectionMonths, 1)
              : null,
    );
  }

  /// Calculate current allocation percentage
  double get currentAllocationPercentage {
    if (targetAmount == 0) return 0;
    return ((currentAmount / targetAmount) * 100).clamp(0, 100);
  }

  /// Determine goal status
  SavingsGoalStatus determineStatus(double amount) {
    final curUtil = getCalculatedUtilization(amount);
    if (curUtil >= 100) return SavingsGoalStatus.completed;
    if (curUtil >= 75) return SavingsGoalStatus.nearCompletion;
    if (curUtil >= 25) return SavingsGoalStatus.active;
    return SavingsGoalStatus.pending;
  }

  /// Calculate utilization for target tracking
  double getCalculatedUtilization(double amount) {
    if (targetAmount == 0) return 0;
    return ((amount / targetAmount) * 100).clamp(0, 100);
  }

  @override
  String toString() {
    return '$categoryName Goal: ₹${currentAmount.toStringAsFixed(2)}/₹${targetAmount.toStringAsFixed(2)} (${currentAllocationPercentage.toStringAsFixed(0)}%)';
  }
}

/// Savings goal statuses
enum SavingsGoalStatus {
  pending,       // No savings yet (<25%)
  active,        // Building up (25-74%)
  nearCompletion, // Almost there (75-99%)
  completed,     // Reached target (100%+)
}

/// Default monthly income estimate for percentage calculations
const double defaultIncomeMonthlyEstimate = 60000.0;
