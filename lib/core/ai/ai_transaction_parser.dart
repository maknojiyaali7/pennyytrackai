import '../../data/repo_base.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';

class AiParsedResult {
  final TransactionEntity? transaction;
  final String aiResponseText;
  final bool isQueryResultOnly;

  AiParsedResult({
    this.transaction,
    required this.aiResponseText,
    this.isQueryResultOnly = false,
  });
}

class AiTransactionParser {
  static AiParsedResult parseNaturalLanguage(
    String input, {
    double totalBalance = 0.0,
    double totalSpent = 0.0,
    double totalIncome = 0.0,
    List<TransactionEntity> transactions = const [],
  }) {
    final lower = input.toLowerCase().trim();

    // 1. Check for AI Financial Queries (e.g., "how much spent", "kitna kharch hua", "balance", "highest expense", "advice")
    if (lower.contains('kharch') ||
        lower.contains('spent') ||
        lower.contains('how much') ||
        lower.contains('total') ||
        lower.contains('balance') ||
        lower.contains('highest') ||
        lower.contains('advice') ||
        lower.contains('tips') ||
        lower.contains('summary') ||
        lower.contains('status')) {
      if (lower.contains('balance') || lower.contains('baki')) {
        return AiParsedResult(
          isQueryResultOnly: true,
          aiResponseText: '💰 Your current Net Balance is ₹${totalBalance.toStringAsFixed(2)}.\n\n• Income: ₹${totalIncome.toStringAsFixed(0)}\n• Expense: ₹${totalSpent.toStringAsFixed(0)}',
        );
      } else if (lower.contains('highest') || lower.contains('sabse jyada')) {
        final categoryMap = <String, double>{};
        for (final t in transactions) {
          if (t.isExpense) {
            categoryMap[t.categoryName] = (categoryMap[t.categoryName] ?? 0) + t.amount.abs();
          }
        }
        if (categoryMap.isEmpty) {
          return AiParsedResult(
            isQueryResultOnly: true,
            aiResponseText: '📊 You don\'t have any recorded expenses yet!',
          );
        }
        final sorted = categoryMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final highest = sorted.first;
        return AiParsedResult(
          isQueryResultOnly: true,
          aiResponseText: '📌 Your highest spending category is **${highest.key}** with ₹${highest.value.toStringAsFixed(0)} spent.',
        );
      } else if (lower.contains('advice') || lower.contains('tips') || lower.contains('suggest')) {
        return AiParsedResult(
          isQueryResultOnly: true,
          aiResponseText: '💡 **AI Financial Tip**:\n• Keep your daily discretionary spending under ₹500.\n• Try saving at least 20% of your income into your Emergency Fund!\n• Review your monthly category budget limits regularly.',
        );
      } else {
        return AiParsedResult(
          isQueryResultOnly: true,
          aiResponseText: '📊 **Financial Summary**:\n• Net Balance: ₹${totalBalance.toStringAsFixed(2)}\n• Total Income: ₹${totalIncome.toStringAsFixed(0)}\n• Total Expense: ₹${totalSpent.toStringAsFixed(0)}\n• Recorded Transactions: ${transactions.length}',
        );
      }
    }

    // 2. Extract Amount
    double amount = 0.0;
    
    // Check for 'k' notation (e.g., 5k, 25k)
    final kMatch = RegExp(r'(\d+(?:\.\d+)?)\s*k\b').firstMatch(lower);
    if (kMatch != null) {
      final val = double.tryParse(kMatch.group(1)!) ?? 0.0;
      amount = val * 1000;
    } else {
      // Find standard numbers
      final numberMatches = RegExp(r'\b\d+(?:\.\d+)?\b').allMatches(lower);
      if (numberMatches.isNotEmpty) {
        amount = double.tryParse(numberMatches.first.group(0)!) ?? 0.0;
      }
    }

    if (amount <= 0) {
      amount = 50.0; // Fallback default
    }

    // 3. Determine Income vs Expense
    bool isIncome = false;
    if (lower.contains('got') ||
        lower.contains('received') ||
        lower.contains('salary') ||
        lower.contains('credited') ||
        lower.contains('earned') ||
        lower.contains('miley') ||
        lower.contains('moka') ||
        lower.contains('aaya')) {
      isIncome = true;
    }

    // 4. Category Detection with Emoji Matching
    String category = 'Other Expense';
    if (isIncome) {
      category = 'Salary';
      if (lower.contains('freelance') || lower.contains('bonus')) {
        category = 'Other Income';
      }
    } else {
      if (lower.contains('tea') || lower.contains('chai') || lower.contains('coffee') || lower.contains('cafe') || lower.contains('starbucks')) {
        category = 'Cafes';
      } else if (lower.contains('petrol') || lower.contains('fuel') || lower.contains('diesel') || lower.contains('gas')) {
        category = 'Fuel';
      } else if (lower.contains('dinner') || lower.contains('lunch') || lower.contains('pizza') || lower.contains('burger') || lower.contains('food') || lower.contains('restaurant')) {
        category = 'Restaurant';
      } else if (lower.contains('zomato') || lower.contains('swiggy') || lower.contains('delivery')) {
        category = 'Food Delivery';
      } else if (lower.contains('milk') || lower.contains('vegetables') || lower.contains('grocery') || lower.contains('ration') || lower.contains('mart')) {
        category = 'Groceries';
      } else if (lower.contains('auto') || lower.contains('cab') || lower.contains('uber') || lower.contains('ola') || lower.contains('taxi')) {
        category = 'Taxis/Ubers';
      } else if (lower.contains('movie') || lower.contains('cinema') || lower.contains('game') || lower.contains('netflix')) {
        category = 'Entertainment';
      } else if (lower.contains('bill') || lower.contains('electricity') || lower.contains('wifi') || lower.contains('recharge')) {
        category = 'Utilities';
      } else if (lower.contains('shirt') || lower.contains('shoes') || lower.contains('clothes') || lower.contains('shopping')) {
        category = 'Shopping';
      }
    }

    // 5. Payment Method Detection
    String paymentMethod = 'UPI';
    if (lower.contains('cash') || lower.contains('nagad')) {
      paymentMethod = 'Cash';
    } else if (lower.contains('card') || lower.contains('credit') || lower.contains('debit')) {
      paymentMethod = 'Card';
    } else if (lower.contains('netbanking') || lower.contains('bank')) {
      paymentMethod = 'Netbanking';
    }

    // 6. Notes / Description
    String notes = input;
    if (lower.contains('tea') || lower.contains('chai')) {
      notes = 'Tea / Chai';
    } else if (lower.contains('petrol')) {
      notes = 'Petrol';
    } else if (lower.contains('coffee')) {
      notes = 'Coffee';
    }

    final finalAmount = isIncome ? amount : -amount;

    final tx = TransactionEntity(
      id: DBUtils.generateId(),
      timestamp: DateTime.now(),
      amount: finalAmount,
      categoryName: category,
      categoryId: categoryIdForCategory(category),
      notes: notes,
      paymentMethod: paymentMethod,
      location: '',
      status: TransactionStatus.confirmed,
    );

    final aiResponseText = isIncome
        ? '🎉 Awesome! Recorded income of ₹${amount.toStringAsFixed(0)} under "$category" ($paymentMethod).'
        : '🤖 Recorded ₹${amount.toStringAsFixed(0)} expense for "$notes" under $category ($paymentMethod)!';

    return AiParsedResult(transaction: tx, aiResponseText: aiResponseText);
  }
}
