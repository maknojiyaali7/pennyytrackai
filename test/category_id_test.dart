import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

void main() {
  group('categoryIdForCategory', () {
    test('returns the same identifier for repeated calls', () {
      final first = categoryIdForCategory('Groceries');
      final second = categoryIdForCategory('Groceries');

      expect(first, second);
    });

    test('normalizes surrounding whitespace and letter case', () {
      expect(
        categoryIdForCategory('  Groceries '),
        categoryIdForCategory('groceries'),
      );
    });

    test('returns a non-empty identifier for an empty category', () {
      expect(categoryIdForCategory(''), isNotEmpty);
    });
  });
}
