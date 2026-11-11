import 'package:flutter/material.dart';
import '../../features/debts/domain/entities/friend_debt_entity.dart';

class DebtsState extends ValueNotifier<List<FriendDebtEntity>> {
  DebtsState() : super([]);

  void addDebt(FriendDebtEntity debt) {
    final list = List<FriendDebtEntity>.from(value);
    list.insert(0, debt);
    value = List.unmodifiable(list);
  }

  void toggleSettleDebt(String id) {
    final list = List<FriendDebtEntity>.from(value);
    final index = list.indexWhere((d) => d.id == id);
    if (index != -1) {
      final updated = list[index].copyWith(isSettled: !list[index].isSettled);
      list[index] = updated;
      value = List.unmodifiable(list);
    }
  }

  void deleteDebt(String id) {
    final list = List<FriendDebtEntity>.from(value);
    list.removeWhere((d) => d.id == id);
    value = List.unmodifiable(list);
  }

  double get totalLent => value
      .where((d) => !d.isSettled && d.isLent)
      .fold<double>(0.0, (sum, d) => sum + d.absoluteAmount);

  double get totalBorrowed => value
      .where((d) => !d.isSettled && d.isBorrowed)
      .fold<double>(0.0, (sum, d) => sum + d.absoluteAmount);

  double get netBalance => totalLent - totalBorrowed;
}

class DebtsProvider extends InheritedNotifier<DebtsState> {
  const DebtsProvider({
    super.key,
    required DebtsState super.notifier,
    required super.child,
  });

  static DebtsState of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<DebtsProvider>();
    assert(provider != null, 'No DebtsProvider found in context');
    return provider!.notifier!;
  }
}
