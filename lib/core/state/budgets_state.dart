import 'package:flutter/material.dart';

class BudgetsState extends ValueNotifier<Map<String, double>> {
  BudgetsState() : super({});

  void addCategoryBudget(String categoryName, double targetAmount) {
    final currentMap = Map<String, double>.from(value);
    currentMap[categoryName] = targetAmount;
    value = Map.unmodifiable(currentMap);
  }

  void deleteCategoryBudget(String categoryName) {
    final currentMap = Map<String, double>.from(value);
    currentMap.remove(categoryName);
    value = Map.unmodifiable(currentMap);
  }

  void setCategoryBudget(String categoryName, double newTargetAmount) {
    final currentMap = Map<String, double>.from(value);
    currentMap[categoryName] = newTargetAmount;
    value = Map.unmodifiable(currentMap);
  }

  double getCategoryTarget(String categoryName) {
    return value[categoryName] ?? 0.0;
  }

  double get totalMonthlyBudget {
    return value.values.fold<double>(0.0, (sum, target) => sum + target);
  }
}

class BudgetsProvider extends InheritedNotifier<BudgetsState> {
  const BudgetsProvider({
    super.key,
    required BudgetsState super.notifier,
    required super.child,
  });

  static BudgetsState of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<BudgetsProvider>();
    assert(provider != null, 'No BudgetsProvider found in context');
    return provider!.notifier!;
  }
}
