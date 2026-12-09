import 'package:pennyytrackai/core/constants/category_constants.dart' as cat;

/// Represents a financial transaction (income or expense).
class TransactionEntity {
  final String id;
  final DateTime timestamp;

  /// Positive for income, negative for expense, zero for neither.
  final double amount;

  final String categoryName;
  final String categoryId;
  final String notes;
  final String paymentMethod;
  final String location;
  final TransactionStatus status;
  final String? receiptPath;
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

  DateTime get createdAt => timestamp;
  DateTime get date => timestamp;
  String get name => notes.isNotEmpty ? notes : categoryName;
  String get note => notes;
  bool get isIncome => amount > 0;
  bool get isExpense => amount < 0;
  double get amountAbsolute => amount.abs();
  String get type => isIncome ? 'income' : 'expend';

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
        (status) => status.name == json['status'],
        orElse: () => TransactionStatus.confirmed,
      ),
      receiptPath: json['receiptPath'] as String?,
      aiInsight: json['aiInsight'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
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

  String get categoryIcon =>
      cat.Categories.categoryIcons[categoryName] ?? '❓';

  String get categoryColor =>
      cat.Categories.categoryColors[categoryName] ?? '#9E9E9E';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionEntity &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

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

typedef Transaction = TransactionEntity;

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

enum TransactionStatus { pending, confirmed, disputed }

/// Stable category identifier that remains the same across app launches.
String categoryIdForCategory(String categoryName) {
  final normalized = categoryName.trim().toLowerCase();
  var hash = 0x811c9dc5;
  for (final codeUnit in normalized.codeUnits) {
    hash = ((hash ^ codeUnit) * 0x01000193) & 0xffffffff;
  }
  return hash.toString();
}

extension TransactionEntityExtensions on TransactionEntity {
  Map<String, dynamic> mapToModel() => toJson();
}
