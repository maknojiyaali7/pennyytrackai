import 'package:flutter/material.dart';

import '../../data/savings_repository.dart';
import '../../features/savings/domain/entities/savings_deposit_entity.dart';
import '../../features/savings/domain/entities/savings_goal_entity.dart';
import '../../features/savings/domain/services/savings_calculator.dart';

class SavingsState extends ValueNotifier<List<SavingsGoalEntity>> {
  final SavingsStore _repository;

  late Future<void> ready;
  Object? loadError;
  bool isLoading = true;

  SavingsState({SavingsStore? repository})
      : _repository = repository ?? const SavingsRepository(),
        super(const []) {
    ready = loadGoals();
  }

  Future<void> loadGoals() {
    final future = _loadGoals();
    ready = future;
    return future;
  }

  Future<void> _loadGoals() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      value = List.unmodifiable(await _repository.loadGoals());
    } catch (error) {
      loadError = error;
      debugPrint('Error loading savings goals: $error');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addGoal(SavingsGoalEntity goal) async {
    await ready;
    if (!goal.targetAmount.isFinite || goal.targetAmount <= 0) {
      throw ArgumentError.value(goal.targetAmount, 'goal.targetAmount');
    }
    if (!goal.currentAmount.isFinite || goal.currentAmount < 0) {
      throw ArgumentError.value(goal.currentAmount, 'goal.currentAmount');
    }
    await _repository.saveGoal(goal);
    loadError = null;
    value = List.unmodifiable([goal, ...value.where((item) => item.id != goal.id)]);
  }

  Future<void> depositToGoal(
    String id,
    double depositAmount, {
    DateTime? date,
    String note = '',
  }) async {
    await ready;
    if (!depositAmount.isFinite || depositAmount <= 0) {
      throw ArgumentError.value(depositAmount, 'depositAmount');
    }
    final index = value.indexWhere((goal) => goal.id == id);
    if (index == -1) throw StateError('Savings goal $id was not found.');

    final currentGoal = value[index];
    final newCurrent = currentGoal.currentAmount + depositAmount;
    final deposit = SavingsDepositEntity(
      id: '${DateTime.now().microsecondsSinceEpoch}-$id',
      goalId: id,
      amount: depositAmount,
      date: date ?? DateTime.now(),
      note: note,
    );
    final previousDeposits = await _repository.loadDeposits(id);
    final projectedDate = newCurrent >= currentGoal.targetAmount
        ? deposit.date
        : SavingsCalculator.projectedCompletionDate(
            currentAmount: newCurrent,
            targetAmount: currentGoal.targetAmount,
            deposits: [...previousDeposits, deposit],
            asOf: deposit.date,
          );
    final updated = SavingsGoalEntity(
      id: currentGoal.id,
      categoryId: currentGoal.categoryId,
      categoryName: currentGoal.categoryName,
      currentAmount: newCurrent,
      targetAmount: currentGoal.targetAmount,
      targetAllocationPercentage: currentGoal.targetAllocationPercentage,
      projectedCompletionDate: projectedDate,
      status: currentGoal.determineStatus(newCurrent),
    );

    await _repository.recordDeposit(
      updatedGoal: updated,
      deposit: deposit,
    );
    final goals = List<SavingsGoalEntity>.from(value);
    goals[index] = updated;
    loadError = null;
    value = List.unmodifiable(goals);
  }

  Future<List<SavingsDepositEntity>> loadDepositHistory(String goalId) async {
    await ready;
    return _repository.loadDeposits(goalId);
  }

  Future<void> deleteGoal(String id) async {
    await ready;
    await _repository.deleteGoal(id);
    loadError = null;
    value = List.unmodifiable(value.where((goal) => goal.id != id));
  }
}

class SavingsProvider extends InheritedNotifier<SavingsState> {
  const SavingsProvider({
    super.key,
    required SavingsState super.notifier,
    required super.child,
  });

  static SavingsState of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<SavingsProvider>();
    assert(provider != null, 'No SavingsProvider found in context');
    return provider!.notifier!;
  }
}
