import '../../data/repo_base.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';
import 'parsed_transaction_intent.dart';

class AiTransactionParser {
  /// Parses natural language input into a strongly typed [ParsedTransactionIntent].
  ///
  /// Safe parsing rules:
  /// 1. Never uses a default fallback amount (e.g. ₹50).
  /// 2. Asks for clarification if amount is missing or invalid.
  /// 3. Asks for clarification if transaction type (income vs expense) is ambiguous.
  /// 4. Does not automatically persist transactions; returns proposed structure for user confirmation.
  static ParsedTransactionIntent parseNaturalLanguage(
    String input, {
    double totalBalance = 0.0,
    double totalSpent = 0.0,
    double totalIncome = 0.0,
    List<TransactionEntity> transactions = const [],
    ParsedTransactionIntent? previousContext,
  }) {
    final rawTrimmed = input.trim();
    if (rawTrimmed.isEmpty) {
      return const ParsedTransactionIntent(
        intentType: IntentType.unknown,
        aiResponseText: 'Please enter a query or transaction detail.',
      );
    }

    final lower = rawTrimmed.toLowerCase();

    // 1. Check for AI Financial Queries first (e.g., "how much spent", "balance", "summary", etc.)
    if (_isQueryInput(lower)) {
      return _buildQueryResponse(
        lower: lower,
        totalBalance: totalBalance,
        totalSpent: totalSpent,
        totalIncome: totalIncome,
        transactions: transactions,
      );
    }

    // 2. Multi-turn Clarification Context Merge
    if (previousContext != null && previousContext.needsClarification) {
      final merged = _mergeContext(rawTrimmed, lower, previousContext);
      if (merged != null) return merged;
    }

    // 3. Amount Extraction & Validation
    final ExtractedAmount extractedAmount = _extractAmount(lower);

    // Validate non-finite or negative amounts explicitly
    if (extractedAmount.hasNegative || extractedAmount.hasNonFinite) {
      return ParsedTransactionIntent(
        intentType: IntentType.unknown,
        validationError: 'Invalid amount. Amount must be a positive number.',
        aiResponseText: '⚠️ Amount must be a valid positive number.',
      );
    }

    final double? amount = extractedAmount.value;

    // 4. Determine Income vs Expense
    final IntentTransactionType transactionType = _determineTransactionType(lower);

    // 5. Category Identification
    final String categoryName = _detectCategory(lower, transactionType);

    // 6. Date Extraction (Today vs Yesterday vs Default)
    final DateTime transactionDate = _extractDate(lower);

    // 7. Payment Method Detection
    final String paymentMethod = _detectPaymentMethod(lower);

    // 8. Notes / Description / Merchant Extraction
    final String notes = _extractNotes(rawTrimmed, lower, categoryName);

    // Check for missing mandatory fields (Rule 4: Mandatory Clarifications)
    final missing = <MissingField>[];
    if (amount == null || amount <= 0) {
      missing.add(MissingField.amount);
    }
    if (transactionType == IntentTransactionType.unclear) {
      missing.add(MissingField.transactionType);
    }

    if (missing.isNotEmpty) {
      String clarificationPrompt = '';
      if (missing.contains(MissingField.amount) && missing.contains(MissingField.transactionType)) {
        clarificationPrompt = 'Did you receive or spend money for "$notes"? And what was the amount?';
      } else if (missing.contains(MissingField.amount)) {
        final actionText = transactionType == IntentTransactionType.income ? 'receive' : 'spend';
        clarificationPrompt = 'How much did you $actionText for "$notes"?';
      } else if (missing.contains(MissingField.transactionType)) {
        clarificationPrompt = 'Is ₹${amount?.toStringAsFixed(0)} for "$notes" an income or an expense?';
      }

      return ParsedTransactionIntent(
        intentType: IntentType.needClarification,
        transactionType: transactionType,
        amount: amount,
        categoryName: categoryName,
        date: transactionDate,
        notes: notes,
        paymentMethod: paymentMethod,
        missingFields: missing,
        clarificationPrompt: clarificationPrompt,
        aiResponseText: '🤔 $clarificationPrompt',
      );
    }

    // Unambiguous transaction details extracted — build proposed TransactionEntity for preview
    final isIncome = transactionType == IntentTransactionType.income;
    final signedAmount = isIncome ? amount! : -amount!;

    final proposedTx = TransactionEntity(
      id: DBUtils.generateId(),
      timestamp: transactionDate,
      amount: signedAmount,
      categoryName: categoryName,
      categoryId: categoryIdForCategory(categoryName),
      notes: notes,
      paymentMethod: paymentMethod,
      location: '',
      status: TransactionStatus.confirmed,
    );

    final actionLabel = isIncome ? 'Income' : 'Expense';
    final aiResponseText = 'Please confirm proposed $actionLabel:\n'
        '• Amount: ₹${amount.toStringAsFixed(2)}\n'
        '• Category: $categoryName\n'
        '• Payment: $paymentMethod\n'
        '• Date: ${_formatDateLabel(transactionDate)}';

    return ParsedTransactionIntent(
      intentType: IntentType.createTransaction,
      transactionType: transactionType,
      amount: amount,
      categoryName: categoryName,
      date: transactionDate,
      notes: notes,
      paymentMethod: paymentMethod,
      pendingTransaction: proposedTx,
      aiResponseText: aiResponseText,
    );
  }

  // --- Query Handling Helpers ---

  static bool _isQueryInput(String lower) {
    // Explicit question/query terms
    return lower.contains('how much spent') ||
        lower.contains('how much did i spend') ||
        lower.contains('what is my balance') ||
        lower.contains('my balance') ||
        lower.contains('total balance') ||
        lower.contains('highest expense') ||
        lower.contains('highest spending') ||
        lower.contains('financial advice') ||
        lower.contains('financial tips') ||
        lower.contains('spending summary') ||
        lower == 'balance' ||
        lower == 'summary' ||
        lower == 'tips' ||
        lower == 'advice';
  }

  static ParsedTransactionIntent _buildQueryResponse({
    required String lower,
    required double totalBalance,
    required double totalSpent,
    required double totalIncome,
    required List<TransactionEntity> transactions,
  }) {
    String text;
    if (lower.contains('balance') || lower.contains('baki')) {
      text = '💰 Your current Net Balance is ₹${totalBalance.toStringAsFixed(2)}.\n\n• Income: ₹${totalIncome.toStringAsFixed(0)}\n• Expense: ₹${totalSpent.toStringAsFixed(0)}';
    } else if (lower.contains('highest') || lower.contains('sabse jyada')) {
      final categoryMap = <String, double>{};
      for (final t in transactions) {
        if (t.isExpense) {
          categoryMap[t.categoryName] = (categoryMap[t.categoryName] ?? 0) + t.amount.abs();
        }
      }
      if (categoryMap.isEmpty) {
        text = '📊 You don\'t have any recorded expenses yet!';
      } else {
        final sorted = categoryMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final highest = sorted.first;
        text = '📌 Your highest spending category is **${highest.key}** with ₹${highest.value.toStringAsFixed(0)} spent.';
      }
    } else if (lower.contains('advice') || lower.contains('tips') || lower.contains('suggest')) {
      text = '💡 **AI Financial Tip**:\n• Keep your daily discretionary spending under ₹500.\n• Try saving at least 20% of your income into your Emergency Fund!\n• Review your monthly category budget limits regularly.';
    } else {
      text = '📊 **Financial Summary**:\n• Net Balance: ₹${totalBalance.toStringAsFixed(2)}\n• Total Income: ₹${totalIncome.toStringAsFixed(0)}\n• Total Expense: ₹${totalSpent.toStringAsFixed(0)}\n• Recorded Transactions: ${transactions.length}';
    }

    return ParsedTransactionIntent(
      intentType: IntentType.queryInfo,
      isQueryResultOnly: true,
      aiResponseText: text,
    );
  }

  // --- Multi-turn Context Merging ---

  static ParsedTransactionIntent? _mergeContext(
    String rawTrimmed,
    String lower,
    ParsedTransactionIntent previous,
  ) {
    // If previous was missing amount, check if user provided a valid amount
    if (previous.missingFields.contains(MissingField.amount)) {
      final ExtractedAmount ext = _extractAmount(lower);
      if (ext.value != null && ext.value! > 0) {
        final mergedIntent = previous.copyWith(
          amount: ext.value,
          missingFields: previous.missingFields.where((f) => f != MissingField.amount).toList(),
        );

        // Re-evaluate with updated amount
        return parseNaturalLanguage(
          '${mergedIntent.transactionType == IntentTransactionType.income ? "received" : "spent"} ${ext.value} on ${mergedIntent.notes ?? "expense"}',
        );
      }
    }

    // If previous was missing transaction type, check if user clarified (income vs expense)
    if (previous.missingFields.contains(MissingField.transactionType)) {
      final IntentTransactionType clarifiedType = _determineTransactionType(lower);
      if (clarifiedType != IntentTransactionType.unclear) {
        final mergedAmount = previous.amount ?? _extractAmount(lower).value;
        final notes = previous.notes ?? rawTrimmed;

        return parseNaturalLanguage(
          '${clarifiedType == IntentTransactionType.income ? "received" : "spent"} ${mergedAmount ?? ""} $notes',
        );
      }
    }

    return null;
  }

  // --- Field Extractors ---

  static ExtractedAmount _extractAmount(String lower) {
    // Check for negative amounts (e.g. -100 or -₹100)
    if (RegExp(r'-\s*₹?\s*\d+').hasMatch(lower)) {
      return const ExtractedAmount(hasNegative: true);
    }

    // Check for 'k' notation (e.g., 5k, 25k, 15.5k)
    final kMatch = RegExp(r'(?:₹\s*)?(\d+(?:\.\d+)?)\s*k\b').firstMatch(lower);
    if (kMatch != null) {
      final val = double.tryParse(kMatch.group(1)!) ?? 0.0;
      if (val.isNaN || val.isInfinite) return const ExtractedAmount(hasNonFinite: true);
      if (val > 0) return ExtractedAmount(value: val * 1000);
    }

    // Match numbers with rupees/rs or ₹ prefix or standalone numbers
    final numberMatches = RegExp(r'(?:₹\s*|rs\.?\s*|rupees\s*)?(\d+(?:\.\d+)?)(?:\s*rupees|\s*rs)?\b').allMatches(lower);

    for (final match in numberMatches) {
      final matchedStr = match.group(1);
      if (matchedStr != null) {
        final val = double.tryParse(matchedStr);
        if (val != null) {
          if (val.isNaN || val.isInfinite) return const ExtractedAmount(hasNonFinite: true);
          if (val > 0) return ExtractedAmount(value: val);
        }
      }
    }

    return const ExtractedAmount();
  }

  static IntentTransactionType _determineTransactionType(String lower) {
    final hasIncome = lower.contains('got') ||
        lower.contains('received') ||
        lower.contains('salary') ||
        lower.contains('credited') ||
        lower.contains('earned') ||
        lower.contains('miley') ||
        lower.contains('moka') ||
        lower.contains('income') ||
        lower.contains('refund') ||
        lower.contains('aaya');

    final hasExpense = lower.contains('spent') ||
        lower.contains('paid') ||
        lower.contains('bought') ||
        lower.contains('pi li') ||
        lower.contains('kharch') ||
        lower.contains('diye') ||
        lower.contains('purchase') ||
        lower.contains('de diya') ||
        lower.contains('tea') ||
        lower.contains('coffee') ||
        lower.contains('petrol') ||
        lower.contains('lunch') ||
        lower.contains('dinner') ||
        lower.contains('groceries') ||
        lower.contains('medicine') ||
        lower.contains('cab') ||
        lower.contains('uber') ||
        lower.contains('swiggy') ||
        lower.contains('zomato');

    if (hasIncome && !hasExpense) return IntentTransactionType.income;
    if (hasExpense && !hasIncome) return IntentTransactionType.expense;

    // Default heuristic if user explicitly mentions "income" or "expense"
    if (lower.contains('income')) return IntentTransactionType.income;
    if (lower.contains('expense') || lower.contains('expenditure')) return IntentTransactionType.expense;

    return IntentTransactionType.unclear;
  }

  static String _detectCategory(String lower, IntentTransactionType type) {
    if (type == IntentTransactionType.income) {
      if (lower.contains('freelance')) return 'Freelance';
      if (lower.contains('bonus')) return 'Bonus';
      if (lower.contains('investment') || lower.contains('dividend')) return 'Investments';
      return 'Salary';
    }

    if (lower.contains('tea') || lower.contains('chai') || lower.contains('coffee') || lower.contains('cafe') || lower.contains('starbucks')) {
      return 'Cafes';
    }
    if (lower.contains('petrol') || lower.contains('fuel') || lower.contains('diesel') || lower.contains('gas')) {
      return 'Fuel';
    }
    if (lower.contains('dinner') || lower.contains('lunch') || lower.contains('pizza') || lower.contains('burger') || lower.contains('food') || lower.contains('restaurant')) {
      return 'Restaurant';
    }
    if (lower.contains('zomato') || lower.contains('swiggy') || lower.contains('delivery')) {
      return 'Food Delivery';
    }
    if (lower.contains('milk') || lower.contains('vegetables') || lower.contains('grocery') || lower.contains('groceries') || lower.contains('ration') || lower.contains('mart')) {
      return 'Groceries';
    }
    if (lower.contains('auto') || lower.contains('cab') || lower.contains('uber') || lower.contains('ola') || lower.contains('taxi')) {
      return 'Taxis/Ubers';
    }
    if (lower.contains('movie') || lower.contains('cinema') || lower.contains('game') || lower.contains('netflix') || lower.contains('entertainment')) {
      return 'Entertainment';
    }
    if (lower.contains('bill') || lower.contains('electricity') || lower.contains('wifi') || lower.contains('recharge') || lower.contains('utilities')) {
      return 'Utilities';
    }
    if (lower.contains('medicine') || lower.contains('doctor') || lower.contains('pharmacy') || lower.contains('health')) {
      return 'Health & Fitness';
    }
    if (lower.contains('shirt') || lower.contains('shoes') || lower.contains('clothes') || lower.contains('shopping')) {
      return 'Shopping';
    }

    return 'Other Expense';
  }

  static DateTime _extractDate(String lower) {
    final now = DateTime.now();
    if (lower.contains('yesterday') || lower.contains('kal') && !lower.contains('aaj')) {
      return DateTime(now.year, now.month, now.day - 1, now.hour, now.minute);
    }
    return now;
  }

  static String _detectPaymentMethod(String lower) {
    if (lower.contains('cash') || lower.contains('nagad')) return 'Cash';
    if (lower.contains('card') || lower.contains('credit') || lower.contains('debit')) return 'Card';
    if (lower.contains('netbanking') || lower.contains('bank')) return 'Netbanking';
    return 'UPI';
  }

  static String _extractNotes(String rawTrimmed, String lower, String categoryName) {
    if (lower.contains('tea') || lower.contains('chai')) return 'Tea / Chai';
    if (lower.contains('coffee')) return 'Coffee';
    if (lower.contains('petrol') || lower.contains('fuel')) return 'Petrol / Fuel';
    if (lower.contains('medicine')) return 'Medicine';
    if (lower.contains('lunch')) return 'Lunch';
    if (lower.contains('dinner')) return 'Dinner';
    if (lower.contains('groceries') || lower.contains('grocery')) return 'Groceries';
    if (lower.contains('salary')) return 'Monthly Salary';
    return rawTrimmed;
  }

  static String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(date.year, date.month, date.day);

    final diff = today.difference(targetDate).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${date.day}/${date.month}/${date.year}';
  }
}

class ExtractedAmount {
  final double? value;
  final bool hasNegative;
  final bool hasNonFinite;

  const ExtractedAmount({
    this.value,
    this.hasNegative = false,
    this.hasNonFinite = false,
  });
}
