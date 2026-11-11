/// Represents a budget category (income or expense)
class CategoryEntity {
  final String id;
  final String name;
  final DateTime createdAt;
  final bool isSystemCategory;
  
  /// Budget target for this category (0.0 = no limit)
  final double targetAmount;
  
  /// Actual spending/earning for the current period
  final double actualAmount;
  
  /// Percentage utilization of budget
  final double utilizationPercentage;

  CategoryEntity({
    required this.id,
    required this.name,
    required this.createdAt,
    this.isSystemCategory = false,
    this.targetAmount = 0.0,
    this.actualAmount = 0.0,
    this.utilizationPercentage = 0.0,
  });

  /// Check if category is expense type (not income)
  bool get isExpense => !name.contains('Income');

  @override
  String toString() {
    return '$id - $name (${isExpense ? 'Expense' : 'Income'})';
  }
}
