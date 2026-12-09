import 'package:flutter/material.dart';

import '../../data/budget_repository.dart';

class BudgetsState extends ValueNotifier<Map<String, double>> {
  final BudgetStore _repository;
  final DateTime _month;

  late Future<void> ready;
  Object? loadError;
  bool isLoading = true;

  static DateTime _normalizeMonth(DateTime? month) {
    final date = month ?? DateTime.now();
    return DateTime(date.year, date.month);
  }

  BudgetsState({
    BudgetStore? repository,
    DateTime? month,
  })  : _repository = repository ?? const BudgetRepository(),
        _month = _normalizeMonth(month),
        super(const {}) {
    ready = loadBudgets();
  }

  Future<void> loadBudgets() {
    final future = _loadBudgets();
    ready = future;
    return future;
  }

  Future<void> _loadBudgets() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      final budgets = await _repository.loadForMonth(_month);
      value = Map.unmodifiable(budgets);
    } catch (error) {
      loadError = error;
      debugPrint('Error loading budgets: $error');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addCategoryBudget(String categoryName, double targetAmount) {
    return setCategoryBudget(categoryName, targetAmount);
  }

  Future<void> setCategoryBudget(
    String categoryName,
    double newTargetAmount,
  ) async {
    await ready;
    final normalizedName = categoryName.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(categoryName, 'categoryName');
    }
    if (!newTargetAmount.isFinite || newTargetAmount <= 0) {
      throw ArgumentError.value(newTargetAmount, 'newTargetAmount');
    }

    // Persist first. Do not show a changed value if SQLite rejects the write.
    await _repository.saveForMonth(
      categoryName: normalizedName,
      targetAmount: newTargetAmount,
      month: _month,
    );

    final currentMap = Map<String, double>.from(value);
    currentMap[normalizedName] = newTargetAmount;
    value = Map.unmodifiable(currentMap);
  }

  Future<void> deleteCategoryBudget(String categoryName) async {
    await ready;
    await _repository.deleteForMonth(
      categoryName: categoryName,
      month: _month,
    );

    final currentMap = Map<String, double>.from(value);
    currentMap.remove(categoryName);
    value = Map.unmodifiable(currentMap);
  }

  double getCategoryTarget(String categoryName) => value[categoryName] ?? 0.0;

  double get totalMonthlyBudget =>
      value.values.fold<double>(0.0, (sum, target) => sum + target);
}

class BudgetsProvider extends InheritedNotifier<BudgetsState> {
  const BudgetsProvider({
    super.key,
    required BudgetsState super.notifier,
    required super.child,
  });

  static BudgetsState of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<BudgetsProvider>();
    assert(provider != null, 'No BudgetsProvider found in context');
    return provider!.notifier!;
  }
}
