import 'package:flutter/material.dart';
import '../../features/savings/domain/entities/savings_goal_entity.dart';

class SavingsState extends ValueNotifier<List<SavingsGoalEntity>> {
  SavingsState() : super([]);

  void addGoal(SavingsGoalEntity goal) {
    final list = List<SavingsGoalEntity>.from(value);
    list.insert(0, goal);
    value = List.unmodifiable(list);
  }

  void depositToGoal(String id, double depositAmount) {
    final list = List<SavingsGoalEntity>.from(value);
    final index = list.indexWhere((g) => g.id == id);
    if (index != -1) {
      final currentGoal = list[index];
      final newCurrent = (currentGoal.currentAmount + depositAmount).clamp(0.0, currentGoal.targetAmount * 2);
      final updated = SavingsGoalEntity(
        id: currentGoal.id,
        categoryId: currentGoal.categoryId,
        categoryName: currentGoal.categoryName,
        currentAmount: newCurrent,
        targetAmount: currentGoal.targetAmount,
        targetAllocationPercentage: currentGoal.targetAllocationPercentage,
        projectedCompletionDate: currentGoal.projectedCompletionDate,
        status: newCurrent >= currentGoal.targetAmount
            ? SavingsGoalStatus.completed
            : SavingsGoalStatus.active,
      );
      list[index] = updated;
      value = List.unmodifiable(list);
    }
  }

  void deleteGoal(String id) {
    final list = List<SavingsGoalEntity>.from(value);
    list.removeWhere((g) => g.id == id);
    value = List.unmodifiable(list);
  }
}

class SavingsProvider extends InheritedNotifier<SavingsState> {
  const SavingsProvider({
    super.key,
    required SavingsState super.notifier,
    required super.child,
  });

  static SavingsState of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<SavingsProvider>();
    assert(provider != null, 'No SavingsProvider found in context');
    return provider!.notifier!;
  }
}
