// Import all entity files from their correct locations
export '../features/transactions/domain/entities/transaction_entity.dart';
export '../features/categories/domain/entities/category_entity.dart';
export '../features/budgets/domain/entities/budget_entity.dart';
export '../features/savings/domain/entities/savings_goal_entity.dart';
export '../features/receipts/domain/entities/receipt_entity.dart';

// List of available transaction models/arguments
class TransactionEntityListArguments {
  final String title;
  const TransactionEntityListArguments(this.title);
  
  @override
  String toString() => 'TransactionEntityListArguments($title)';
  
  Map<String, dynamic> toJson() => {'title': title};
}
