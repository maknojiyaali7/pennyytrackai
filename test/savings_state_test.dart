import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/savings_state.dart';
import 'package:pennyytrackai/data/savings_repository.dart';
import 'package:pennyytrackai/features/savings/domain/entities/savings_deposit_entity.dart';
import 'package:pennyytrackai/features/savings/domain/entities/savings_goal_entity.dart';

class FakeSavingsStore implements SavingsStore {
  final List<SavingsGoalEntity> goals = [];
  final Map<String, List<SavingsDepositEntity>> deposits = {};
  bool failWrites = false;

  @override
  Future<List<SavingsGoalEntity>> loadGoals() async => List.of(goals);

  @override
  Future<void> saveGoal(SavingsGoalEntity goal) async {
    if (failWrites) throw StateError('save failed');
    goals.removeWhere((item) => item.id == goal.id);
    goals.insert(0, goal);
  }

  @override
  Future<void> recordDeposit({
    required SavingsGoalEntity updatedGoal,
    required SavingsDepositEntity deposit,
  }) async {
    if (failWrites) throw StateError('deposit failed');
    final index = goals.indexWhere((goal) => goal.id == updatedGoal.id);
    if (index == -1) throw StateError('goal not found');
    goals[index] = updatedGoal;
    deposits.putIfAbsent(updatedGoal.id, () => []).insert(0, deposit);
  }

  @override
  Future<List<SavingsDepositEntity>> loadDeposits(String goalId) async =>
      List.of(deposits[goalId] ?? const []);

  @override
  Future<void> deleteGoal(String goalId) async {
    if (failWrites) throw StateError('delete failed');
    goals.removeWhere((goal) => goal.id == goalId);
    deposits.remove(goalId);
  }
}

SavingsGoalEntity goal({
  double current = 0,
  double target = 1000,
}) =>
    SavingsGoalEntity(
      id: 'goal-1',
      categoryId: 'category-1',
      categoryName: 'Emergency Fund',
      currentAmount: current,
      targetAmount: target,
    );

void main() {
  group('SavingsState persistence', () {
    test('loads saved goals during initialization', () async {
      final store = FakeSavingsStore()..goals.add(goal(current: 250));
      final state = SavingsState(repository: store);

      await state.ready;

      expect(state.value, hasLength(1));
      expect(state.value.single.currentAmount, 250);
      expect(state.isLoading, isFalse);
      state.dispose();
    });

    test('persists a new savings goal', () async {
      final store = FakeSavingsStore();
      final state = SavingsState(repository: store);
      await state.ready;

      await state.addGoal(goal());

      expect(store.goals, hasLength(1));
      expect(state.value.single.id, 'goal-1');
      state.dispose();
    });

    test('records every deposit and allows savings above target', () async {
      final store = FakeSavingsStore()..goals.add(goal(current: 100, target: 1000));
      final state = SavingsState(repository: store);
      await state.ready;

      await state.depositToGoal(
        'goal-1',
        2500,
        date: DateTime(2026, 12, 9),
        note: 'Bonus',
      );

      expect(state.value.single.currentAmount, 2600);
      expect(state.value.single.status, SavingsGoalStatus.completed);
      final history = await state.loadDepositHistory('goal-1');
      expect(history, hasLength(1));
      expect(history.single.amount, 2500);
      expect(history.single.note, 'Bonus');
      state.dispose();
    });

    test('does not change goal state when deposit persistence fails', () async {
      final store = FakeSavingsStore()
        ..goals.add(goal(current: 100))
        ..failWrites = true;
      final state = SavingsState(repository: store);
      await state.ready;

      await expectLater(
        state.depositToGoal('goal-1', 50),
        throwsA(isA<StateError>()),
      );

      expect(state.value.single.currentAmount, 100);
      state.dispose();
    });

    test('deletes goal and its deposit history', () async {
      final store = FakeSavingsStore()..goals.add(goal());
      store.deposits['goal-1'] = [
        SavingsDepositEntity(
          id: 'deposit-1',
          goalId: 'goal-1',
          amount: 100,
          date: DateTime(2026, 12, 9),
        ),
      ];
      final state = SavingsState(repository: store);
      await state.ready;

      await state.deleteGoal('goal-1');

      expect(state.value, isEmpty);
      expect(store.deposits.containsKey('goal-1'), isFalse);
      state.dispose();
    });

    test('rejects invalid deposit amounts', () async {
      final store = FakeSavingsStore()..goals.add(goal());
      final state = SavingsState(repository: store);
      await state.ready;

      await expectLater(
        state.depositToGoal('goal-1', 0),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        state.depositToGoal('goal-1', -5),
        throwsA(isA<ArgumentError>()),
      );
      state.dispose();
    });
  });
}
