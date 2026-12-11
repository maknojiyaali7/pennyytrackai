class ReceiptLineItem {
  final String description;
  final double? amount;
  final int quantity;

  const ReceiptLineItem({
    required this.description,
    this.amount,
    this.quantity = 1,
  });

  Map<String, dynamic> toJson() => {
        'description': description,
        'amount': amount,
        'quantity': quantity,
      };

  factory ReceiptLineItem.fromJson(Map<String, dynamic> json) {
    return ReceiptLineItem(
      description: json['description']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

class ExtractedReceiptData {
  final String rawText;
  final String merchantName;
  final double? totalAmount;
  final double? subtotal;
  final double? taxAmount;
  final double? discountAmount;
  final DateTime? receiptDate;
  final String currency;
  final String suggestedCategory;
  final List<ReceiptLineItem> lineItems;
  final double confidence;
  final List<String> uncertainFields;
  final bool isReadable;
  final String? errorMessage;

  const ExtractedReceiptData({
    required this.rawText,
    required this.merchantName,
    this.totalAmount,
    this.subtotal,
    this.taxAmount,
    this.discountAmount,
    this.receiptDate,
    this.currency = 'INR',
    this.suggestedCategory = 'Groceries',
    this.lineItems = const [],
    this.confidence = 1.0,
    this.uncertainFields = const [],
    this.isReadable = true,
    this.errorMessage,
  });

  bool get isAmountUncertain =>
      totalAmount == null || totalAmount! <= 0 || uncertainFields.contains('totalAmount');

  bool get isDateUncertain => receiptDate == null || uncertainFields.contains('receiptDate');

  ExtractedReceiptData copyWith({
    String? rawText,
    String? merchantName,
    double? totalAmount,
    double? subtotal,
    double? taxAmount,
    double? discountAmount,
    DateTime? receiptDate,
    String? currency,
    String? suggestedCategory,
    List<ReceiptLineItem>? lineItems,
    double? confidence,
    List<String>? uncertainFields,
    bool? isReadable,
    String? errorMessage,
  }) {
    return ExtractedReceiptData(
      rawText: rawText ?? this.rawText,
      merchantName: merchantName ?? this.merchantName,
      totalAmount: totalAmount ?? this.totalAmount,
      subtotal: subtotal ?? this.subtotal,
      taxAmount: taxAmount ?? this.taxAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      receiptDate: receiptDate ?? this.receiptDate,
      currency: currency ?? this.currency,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
      lineItems: lineItems ?? this.lineItems,
      confidence: confidence ?? this.confidence,
      uncertainFields: uncertainFields ?? this.uncertainFields,
      isReadable: isReadable ?? this.isReadable,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  Map<String, dynamic> toJson() => {
        'rawText': rawText,
        'merchantName': merchantName,
        'totalAmount': totalAmount,
        'subtotal': subtotal,
        'taxAmount': taxAmount,
        'discountAmount': discountAmount,
        'receiptDate': receiptDate?.toIso8601String(),
        'currency': currency,
        'suggestedCategory': suggestedCategory,
        'lineItems': lineItems.map((item) => item.toJson()).toList(),
        'confidence': confidence,
        'uncertainFields': uncertainFields,
        'isReadable': isReadable,
        'errorMessage': errorMessage,
      };
}
