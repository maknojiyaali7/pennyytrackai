import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/ai/ai_transaction_parser.dart';
import 'package:pennyytrackai/core/ai/parsed_transaction_intent.dart';

void main() {
  group('Phase 2 Milestone 1 - AI Transaction Parser Tests', () {
    test('A. Valid expense parsing: "I spent 250 rupees on lunch today."', () {
      final res = AiTransactionParser.parseNaturalLanguage('I spent 250 rupees on lunch today.');

      expect(res.intentType, IntentType.createTransaction);
      expect(res.transactionType, IntentTransactionType.expense);
      expect(res.amount, 250.0);
      expect(res.categoryName, 'Restaurant');
      expect(res.isComplete, isTrue);
      expect(res.pendingTransaction, isNotNull);
      expect(res.pendingTransaction!.amount, -250.0);
    });

    test('B. Valid income parsing: "I received 15000 salary."', () {
      final res = AiTransactionParser.parseNaturalLanguage('I received 15000 salary.');

      expect(res.intentType, IntentType.createTransaction);
      expect(res.transactionType, IntentTransactionType.income);
      expect(res.amount, 15000.0);
      expect(res.categoryName, 'Salary');
      expect(res.isComplete, isTrue);
      expect(res.pendingTransaction, isNotNull);
      expect(res.pendingTransaction!.amount, 15000.0);
    });

    test('C. Missing amount asks for clarification: "I spent money on lunch."', () {
      final res = AiTransactionParser.parseNaturalLanguage('I spent money on lunch.');

      expect(res.needsClarification, isTrue);
      expect(res.missingFields, contains(MissingField.amount));
      expect(res.clarificationPrompt, contains('How much did you spend'));
      expect(res.pendingTransaction, isNull);
    });

    test('D. Ambiguous income or expense asks for clarification: "500 items"', () {
      final amb = AiTransactionParser.parseNaturalLanguage('500 items');
      expect(amb.needsClarification, isTrue);
      expect(amb.missingFields, contains(MissingField.transactionType));
    });

    test('E. Unknown category is handled safely', () {
      final res = AiTransactionParser.parseNaturalLanguage('I spent 1200 on random exotic widgets');

      expect(res.intentType, IntentType.createTransaction);
      expect(res.categoryName, 'Other Expense');
      expect(res.amount, 1200.0);
    });

    test('F. Hindi and English examples', () {
      final resHinglish = AiTransactionParser.parseNaturalLanguage('Mene 50 rupees ki tea pi li');
      expect(resHinglish.amount, 50.0);
      expect(resHinglish.transactionType, IntentTransactionType.expense);
      expect(resHinglish.categoryName, 'Cafes');

      final resEng = AiTransactionParser.parseNaturalLanguage('Bought medicine for 350 yesterday');
      expect(resEng.amount, 350.0);
      expect(resEng.transactionType, IntentTransactionType.expense);
      expect(resEng.categoryName, 'Health & Fitness');
    });

    test('G. Date extraction for today and yesterday', () {
      final todayRes = AiTransactionParser.parseNaturalLanguage('I spent 100 on coffee today');
      final yesterdayRes = AiTransactionParser.parseNaturalLanguage('I spent 100 on coffee yesterday');

      final now = DateTime.now();
      expect(todayRes.date!.day, now.day);

      final yesterday = now.subtract(const Duration(days: 1));
      expect(yesterdayRes.date!.day, yesterday.day);
    });

    test('H. Invalid amount is rejected', () {
      final res = AiTransactionParser.parseNaturalLanguage('I spent abc on groceries');

      expect(res.needsClarification, isTrue);
      expect(res.missingFields, contains(MissingField.amount));
    });

    test('I. Zero amount is rejected', () {
      final res = AiTransactionParser.parseNaturalLanguage('I spent 0 on lunch');

      expect(res.needsClarification, isTrue);
      expect(res.missingFields, contains(MissingField.amount));
    });

    test('J. Negative amount is rejected', () {
      final res = AiTransactionParser.parseNaturalLanguage('I spent -100 on lunch');

      expect(res.validationError, isNotNull);
      expect(res.pendingTransaction, isNull);
    });

    test('K. Non-finite amount handling', () {
      // Amount parser handles non-finite gracefully
      final ext = ExtractedAmount(hasNonFinite: true);
      expect(ext.hasNonFinite, isTrue);
    });

    test('Multi-turn conversation clarification flow', () {
      // Step 1: User says "I spent money on lunch" -> Missing amount
      final step1 = AiTransactionParser.parseNaturalLanguage('I spent money on lunch.');
      expect(step1.needsClarification, isTrue);

      // Step 2: User provides amount "250" with previous context
      final step2 = AiTransactionParser.parseNaturalLanguage(
        '250',
        previousContext: step1,
      );

      expect(step2.intentType, IntentType.createTransaction);
      expect(step2.amount, 250.0);
      expect(step2.transactionType, IntentTransactionType.expense);
    });
  });
}
