import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/features/savings/domain/entities/savings_deposit_entity.dart';
import 'package:pennyytrackai/features/savings/domain/services/savings_calculator.dart';

void main() {
  group('SavingsCalculator.projectedCompletionDate', () {
    test('uses average monthly deposits to estimate completion', () {
      final projection = SavingsCalculator.projectedCompletionDate(
        currentAmount: 2000,
        targetAmount: 10000,
        asOf: DateTime(2026, 12, 9),
        deposits: [
          SavingsDepositEntity(
            id: 'd1',
            goalId: 'g1',
            amount: 2000,
            date: DateTime(2026, 11, 5),
          ),
          SavingsDepositEntity(
            id: 'd2',
            goalId: 'g1',
            amount: 2000,
            date: DateTime(2026, 12, 5),
          ),
        ],
      );

      expect(projection, DateTime(2027, 4, 1));
    });

    test('returns null when there is no deposit history', () {
      expect(
        SavingsCalculator.projectedCompletionDate(
          currentAmount: 100,
          targetAmount: 1000,
          deposits: const [],
          asOf: DateTime(2026, 12, 9),
        ),
        isNull,
      );
    });

    test('returns null when the target is already reached', () {
      expect(
        SavingsCalculator.projectedCompletionDate(
          currentAmount: 1000,
          targetAmount: 1000,
          deposits: [
            SavingsDepositEntity(
              id: 'd1',
              goalId: 'g1',
              amount: 100,
              date: DateTime(2026, 12, 1),
            ),
          ],
          asOf: DateTime(2026, 12, 9),
        ),
        isNull,
      );
    });
  });
}
