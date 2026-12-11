import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/savings_state.dart';
import 'package:pennyytrackai/data/savings_repository.dart';
import 'package:pennyytrackai/features/savings/domain/entities/savings_deposit_entity.dart';
import 'package:pennyytrackai/features/savings/domain/entities/savings_goal_entity.dart';
import 'package:pennyytrackai/features/savings/domain/services/savings_calculator.dart';

class InMemorySavingsStore implements SavingsStore {
  final Map<String, SavingsGoalEntity> _goals = {};
  final Map<String, List<SavingsDepositEntity>> _deposits = {};
  bool failWrites = false;

  @override
  Future<List<SavingsGoalEntity>> loadGoals() async {
    return _goals.values.toList();
  }

  @override
  Future<void> saveGoal(SavingsGoalEntity goal) async {
    if (failWrites) throw StateError('DB Save Failed');
    _goals[goal.id] = goal;
  }

  @override
  Future<void> recordDeposit({
    required SavingsGoalEntity updatedGoal,
    required SavingsDepositEntity deposit,
  }) async {
    if (failWrites) throw StateError('DB Deposit Failed');
    _goals[updatedGoal.id] = updatedGoal;
    _deposits.putIfAbsent(updatedGoal.id, () => []).add(deposit);
  }

  @override
  Future<List<SavingsDepositEntity>> loadDeposits(String goalId) async {
    return List.of(_deposits[goalId] ?? []);
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    if (failWrites) throw StateError('DB Delete Failed');
    _goals.remove(goalId);
    _deposits.remove(goalId);
  }
}

void main() {
  group('Phase 1 - Savings Goals Management Scenarios', () {
    late InMemorySavingsStore store;
    late SavingsState state;

    setUp(() async {
      store = InMemorySavingsStore();
      state = SavingsState(repository: store);
      await state.ready;
    });

    tearDown(() {
      state.dispose();
    });

    test('A. Create Goal: Emergency Fund, Target ₹50,000, Initial ₹5,000', () async {
      final goal = SavingsGoalEntity(
        id: 'goal-ef',
        categoryId: 'cat-ef',
        categoryName: 'Emergency Fund',
        currentAmount: 5000.0,
        targetAmount: 50000.0,
      );

      await state.addGoal(goal);

      expect(state.value.length, 1);
      final savedGoal = state.value.first;
      expect(savedGoal.categoryName, 'Emergency Fund');
      expect(savedGoal.currentAmount, 5000.0);
      expect(savedGoal.targetAmount, 50000.0);
      expect(savedGoal.targetAmount - savedGoal.currentAmount, 45000.0);
    });

    test('B & C. Deposit ₹2,000 then ₹3,000: total saved ₹10,000, remaining ₹40,000', () async {
      final goal = SavingsGoalEntity(
        id: 'goal-ef',
        categoryId: 'cat-ef',
        categoryName: 'Emergency Fund',
        currentAmount: 5000.0,
        targetAmount: 50000.0,
      );
      await state.addGoal(goal);

      await state.depositToGoal('goal-ef', 2000.0, note: 'Bonus deposit');
      expect(state.value.first.currentAmount, 7000.0);

      await state.depositToGoal('goal-ef', 3000.0, note: 'Monthly savings');
      expect(state.value.first.currentAmount, 10000.0);
      expect(state.value.first.targetAmount - state.value.first.currentAmount, 40000.0);
    });

    test('D. Deposit History: both deposits recorded with correct amounts and notes', () async {
      final goal = SavingsGoalEntity(
        id: 'goal-ef',
        categoryId: 'cat-ef',
        categoryName: 'Emergency Fund',
        currentAmount: 5000.0,
        targetAmount: 50000.0,
      );
      await state.addGoal(goal);

      final date1 = DateTime(2026, 12, 1);
      final date2 = DateTime(2026, 12, 9);

      await state.depositToGoal('goal-ef', 2000.0, date: date1, note: 'Dep 1');
      await state.depositToGoal('goal-ef', 3000.0, date: date2, note: 'Dep 2');

      final history = await state.loadDepositHistory('goal-ef');
      expect(history.length, 2);
      expect(history[0].amount, 2000.0);
      expect(history[0].note, 'Dep 1');
      expect(history[1].amount, 3000.0);
      expect(history[1].note, 'Dep 2');
    });

    test('E. Projection: calculated based on deposit history, null when no deposits', () {
      final noDepositsProj = SavingsCalculator.projectedCompletionDate(
        currentAmount: 5000.0,
        targetAmount: 50000.0,
        deposits: [],
      );
      expect(noDepositsProj, isNull);

      final deposits = [
        SavingsDepositEntity(
          id: 'dep-1',
          goalId: 'goal-ef',
          amount: 5000.0,
          date: DateTime(2026, 10, 1),
        ),
        SavingsDepositEntity(
          id: 'dep-2',
          goalId: 'goal-ef',
          amount: 5000.0,
          date: DateTime(2026, 11, 1),
        ),
      ];

      final projDate = SavingsCalculator.projectedCompletionDate(
        currentAmount: 10000.0,
        targetAmount: 50000.0,
        deposits: deposits,
        asOf: DateTime(2026, 12, 1),
      );

      expect(projDate, isNotNull);
      expect(projDate!.isAfter(DateTime(2026, 12, 1)), isTrue);
    });

    test('F. Goal Completion: deposit remaining ₹40,000 marks goal as completed and remaining 0', () async {
      final goal = SavingsGoalEntity(
        id: 'goal-ef',
        categoryId: 'cat-ef',
        categoryName: 'Emergency Fund',
        currentAmount: 10000.0,
        targetAmount: 50000.0,
      );
      await state.addGoal(goal);

      await state.depositToGoal('goal-ef', 40000.0, note: 'Lump sum');

      final completedGoal = state.value.first;
      expect(completedGoal.currentAmount, 50000.0);
      expect(completedGoal.status, SavingsGoalStatus.completed);
      expect(completedGoal.targetAmount - completedGoal.currentAmount, 0.0);
    });

    test('G. Validation: rejects invalid deposits (0, negative, NaN, infinity) and invalid target', () async {
      final goal = SavingsGoalEntity(
        id: 'goal-val',
        categoryId: 'cat-val',
        categoryName: 'Car Fund',
        currentAmount: 0.0,
        targetAmount: 100000.0,
      );
      await state.addGoal(goal);

      await expectLater(state.depositToGoal('goal-val', 0.0), throwsA(isA<ArgumentError>()));
      await expectLater(state.depositToGoal('goal-val', -500.0), throwsA(isA<ArgumentError>()));
      await expectLater(state.depositToGoal('goal-val', double.nan), throwsA(isA<ArgumentError>()));
      await expectLater(state.depositToGoal('goal-val', double.infinity), throwsA(isA<ArgumentError>()));

      final invalidGoal = SavingsGoalEntity(
        id: 'goal-invalid',
        categoryId: 'cat-inv',
        categoryName: 'Invalid',
        currentAmount: 0.0,
        targetAmount: -100.0,
      );
      await expectLater(state.addGoal(invalidGoal), throwsA(isA<ArgumentError>()));
    });

    test('H. Persistence: balances and history persist across restart', () async {
      final goal = SavingsGoalEntity(
        id: 'goal-persist',
        categoryId: 'cat-p',
        categoryName: 'Vacation',
        currentAmount: 2000.0,
        targetAmount: 20000.0,
      );
      await state.addGoal(goal);
      await state.depositToGoal('goal-persist', 3000.0, note: 'Save 1');

      final restartedState = SavingsState(repository: store);
      await restartedState.ready;

      expect(restartedState.value.first.currentAmount, 5000.0);
      final history = await restartedState.loadDepositHistory('goal-persist');
      expect(history.length, 1);
      expect(history.first.amount, 3000.0);
      restartedState.dispose();
    });
  });
}
