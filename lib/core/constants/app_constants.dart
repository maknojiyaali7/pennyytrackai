import '../../features/transactions/domain/entities/transaction_entity.dart';
export 'color_constants.dart';

/// App-wide general constants
class AppConstants {
  static const int emptyListLength = 0;

  static const List<String> transactionCategories = [
    'Food',
    'Groceries',
    'Fuel',
    'Rent/Mortgage',
    'Utilities',
    'Entertainment',
    'Shopping',
    'Salary',
    'Business Income',
    'Freelance',
    'Other',
  ];
}

/// Arguments for transaction list screen
class TransactionEntityListArguments {
  final bool filterByExpenseOnly;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? searchQuery;
  final List<TransactionEntity>? transactions;
  
  const TransactionEntityListArguments({
    this.filterByExpenseOnly = false,
    this.startDate,
    this.endDate,
    this.searchQuery,
    this.transactions,
  });
  
  /// Get transactions filtered by various criteria
  List<TransactionEntity> get filteredTransactions {
    if (transactions == null) return [];
    
    var result = List<TransactionEntity>.from(transactions!)
        .where((t) => filterByExpenseOnly ? t.categoryName != 'Income' : true)
        .toList();
    
    if (startDate != null) {
      result = result.where((t) => t.createdAt.year > startDate!.year || 
                                    (t.createdAt.year == startDate!.year && 
                                     t.createdAt.month >= startDate!.month)).toList();
    }
    
    return result;
  }

  /// Get transaction by ID - returns null if not found
  TransactionEntity? getTransactionsById(String id) {
    if (transactions == null) return null;
    try {
      return transactions!.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// Extension to generate route names
extension RouteNamesExtension on int {
  static String getRouteName(int path) => '${'/' * path}$path';
}
