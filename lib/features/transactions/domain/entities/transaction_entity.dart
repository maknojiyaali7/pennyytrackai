import 'package:pennyytrackai/core/constants/category_constants.dart' as cat;

/// Represents a financial transaction (income or expense)
class TransactionEntity {
  final String id;
  final DateTime timestamp;
  
  /// Amount - positive for income, negative for expense
  final double amount;
  
  /// Category of the transaction
  final String categoryName;
  final String categoryId;
  
  /// Description/notes for the transaction
  final String notes;
  
  /// Payment method (Cash, Card, UPI, Netbanking)
  final String paymentMethod;
  
  /// Location where transaction occurred
  final String location;
  
  /// Transaction status
  final TransactionStatus status;
  
  /// Link to receipt file (optional)
  final String? receiptPath;
  
  /// AI-generated insights/tag for this transaction
  final String? aiInsight;

  const TransactionEntity({
    required this.id,
    required this.timestamp,
    required this.amount,
    required this.categoryName,
    required this.categoryId,
    this.notes = '',
    this.paymentMethod = 'Cash',
    this.location = '',
    this.status = TransactionStatus.confirmed,
    this.receiptPath,
    this.aiInsight,
  });

  /// Aliases and helper getters for screen compatibility
  DateTime get createdAt => timestamp;
  DateTime get date => timestamp;
  String get name => notes.isNotEmpty ? notes : categoryName;
  String get note => notes;
  bool get isIncome => amount > 0 || categoryName.toLowerCase().contains('income');
  bool get isExpense => !isIncome;
  double get amountAbsolute => amount.abs();
  String get type => isIncome ? 'income' : 'expend';

  /// Create cash transaction (simple default)
  factory TransactionEntity.cash({
    required String id,
    required DateTime timestamp,
    required double amount,
    required String categoryName,
    String notes = '',
  }) {
    return TransactionEntity(
      id: id,
      timestamp: timestamp,
      amount: amount,
      categoryName: categoryName,
      categoryId: categoryIdForCategory(categoryName),
      notes: notes,
      paymentMethod: 'Cash',
    );
  }

  /// Create card transaction
  factory TransactionEntity.card({
    required String id,
    required DateTime timestamp,
    required double amount,
    required String categoryName,
    String notes = '',
  }) {
    return TransactionEntity(
      id: id,
      timestamp: timestamp,
      amount: amount,
      categoryName: categoryName,
      categoryId: categoryIdForCategory(categoryName),
      notes: notes,
      paymentMethod: 'Card',
    );
  }

  /// Create a transaction from raw data
  factory TransactionEntity.fromJson(Map<String, dynamic> json) {
    return TransactionEntity(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      amount: (json['amount'] as num).toDouble(),
      categoryName: json['categoryName'] as String,
      categoryId: json['categoryId'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      paymentMethod: json['paymentMethod'] as String? ?? 'Cash',
      location: json['location'] as String? ?? '',
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TransactionStatus.confirmed,
      ),
      receiptPath: json['receiptPath'] as String?,
      aiInsight: json['aiInsight'] as String?,
    );
  }

  /// Convert to JSON map
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'amount': amount,
      'categoryName': categoryName,
      'categoryId': categoryId,
      'notes': notes,
      'paymentMethod': paymentMethod,
      'location': location,
      'status': status.name,
      'receiptPath': receiptPath,
      'aiInsight': aiInsight,
    };
  }

  /// Get category icon for this transaction
  String get categoryIcon {
    return cat.Categories.categoryIcons[categoryName] ?? '❓';
  }

  /// Get display color for transaction
  String get categoryColor {
    return cat.Categories.categoryColors[categoryName] ?? '#9E9E9E';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionEntity &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  /// Create copy with new fields (for edits)
  TransactionEntity copyWith({
    String? id,
    DateTime? timestamp,
    double? amount,
    String? categoryName,
    String? categoryId,
    String? notes,
    String? paymentMethod,
    String? location,
    TransactionStatus? status,
    String? receiptPath,
    String? aiInsight,
    String? type,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      amount: amount ?? this.amount,
      categoryName: categoryName ?? this.categoryName,
      categoryId: categoryId ?? this.categoryId,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      location: location ?? this.location,
      status: status ?? this.status,
      receiptPath: receiptPath ?? this.receiptPath,
      aiInsight: aiInsight ?? this.aiInsight,
    );
  }
}

/// Alias for backwards compatibility
typedef Transaction = TransactionEntity;

/// Transaction List wrapper class
class TransactionList {
  static List<TransactionEntity> fromMap(
    List<Map<String, dynamic>> maps, {
    String isExpenseKey = 'type',
  }) {
    return maps.map((map) {
      return TransactionEntity(
        id: map['id']?.toString() ?? '',
        timestamp: map['date'] != null
            ? DateTime.tryParse(map['date'].toString()) ?? DateTime.now()
            : DateTime.now(),
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        categoryName: map['categoryName']?.toString() ?? 'General',
        categoryId: map['categoryId']?.toString() ?? '',
        notes: map['description']?.toString() ?? map['notes']?.toString() ?? '',
      );
    }).toList();
  }
}

/// Transaction status tracking
enum TransactionStatus {
  pending,      // Awaiting confirmation/receipt
  confirmed,    // Fully recorded
  disputed,     // Being reviewed for accuracy
}

/// Helper function to get category ID from name
String categoryIdForCategory(String categoryName) {
  return '${categoryName.hashCode.abs()}';
}

/// Convert to database model map
extension TransactionEntityExtensions on TransactionEntity {
  Map<String, dynamic> mapToModel() {
    return <String, dynamic>{
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'amount': amount,
      'categoryName': categoryName,
      'categoryId': categoryId,
      'notes': notes,
      'paymentMethod': paymentMethod,
      'location': location,
      'status': status.name,
      'receiptPath': receiptPath,
      'aiInsight': aiInsight,
    };
  }
}
