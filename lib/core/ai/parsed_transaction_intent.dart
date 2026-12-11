import '../../features/transactions/domain/entities/transaction_entity.dart';

enum IntentType {
  createTransaction,
  queryInfo,
  needClarification,
  unknown,
}

enum IntentTransactionType {
  income,
  expense,
  unclear,
}

enum MissingField {
  amount,
  transactionType,
  category,
}

/// Strongly-typed model representing parsed AI natural language intent.
class ParsedTransactionIntent {
  final IntentType intentType;
  final IntentTransactionType transactionType;
  final double? amount;
  final String currency;
  final String? categoryName;
  final DateTime? date;
  final String? notes;
  final String? merchant;
  final String? paymentMethod;
  final List<MissingField> missingFields;
  final String? clarificationPrompt;
  final double confidence;
  final String? validationError;
  final String aiResponseText;
  final bool isQueryResultOnly;
  final TransactionEntity? pendingTransaction;

  const ParsedTransactionIntent({
    required this.intentType,
    this.transactionType = IntentTransactionType.unclear,
    this.amount,
    this.currency = 'INR',
    this.categoryName,
    this.date,
    this.notes,
    this.merchant,
    this.paymentMethod,
    this.missingFields = const [],
    this.clarificationPrompt,
    this.confidence = 1.0,
    this.validationError,
    required this.aiResponseText,
    this.isQueryResultOnly = false,
    this.pendingTransaction,
  });

  bool get isComplete =>
      intentType == IntentType.createTransaction &&
      amount != null &&
      amount! > 0 &&
      transactionType != IntentTransactionType.unclear &&
      validationError == null &&
      missingFields.isEmpty;

  bool get needsClarification =>
      intentType == IntentType.needClarification || missingFields.isNotEmpty;

  ParsedTransactionIntent copyWith({
    IntentType? intentType,
    IntentTransactionType? transactionType,
    double? amount,
    String? currency,
    String? categoryName,
    DateTime? date,
    String? notes,
    String? merchant,
    String? paymentMethod,
    List<MissingField>? missingFields,
    String? clarificationPrompt,
    double? confidence,
    String? validationError,
    String? aiResponseText,
    bool? isQueryResultOnly,
    TransactionEntity? pendingTransaction,
  }) {
    return ParsedTransactionIntent(
      intentType: intentType ?? this.intentType,
      transactionType: transactionType ?? this.transactionType,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      categoryName: categoryName ?? this.categoryName,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      merchant: merchant ?? this.merchant,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      missingFields: missingFields ?? this.missingFields,
      clarificationPrompt: clarificationPrompt ?? this.clarificationPrompt,
      confidence: confidence ?? this.confidence,
      validationError: validationError ?? this.validationError,
      aiResponseText: aiResponseText ?? this.aiResponseText,
      isQueryResultOnly: isQueryResultOnly ?? this.isQueryResultOnly,
      pendingTransaction: pendingTransaction ?? this.pendingTransaction,
    );
  }
}
