import 'package:flutter/material.dart';

import '../../data/debt_repository.dart';
import '../../features/debts/domain/entities/debt_repayment_entity.dart';
import '../../features/debts/domain/entities/friend_debt_entity.dart';

class DebtsState extends ValueNotifier<List<FriendDebtEntity>> {
  final DebtStore _repository;

  late Future<void> ready;
  Object? loadError;
  bool isLoading = true;

  DebtsState({DebtStore? repository})
      : _repository = repository ?? const DebtRepository(),
        super(const []) {
    ready = loadDebts();
  }

  Future<void> loadDebts() {
    final future = _loadDebts();
    ready = future;
    return future;
  }

  Future<void> _loadDebts() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      value = List.unmodifiable(await _repository.loadDebts());
    } catch (error) {
      loadError = error;
      debugPrint('Error loading debts: $error');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addDebt(FriendDebtEntity debt) async {
    await ready;
    if (!debt.amount.isFinite || debt.amount <= 0) {
      throw ArgumentError.value(debt.amount, 'debt.amount');
    }
    await _repository.saveDebt(debt.copyWith(amount: debt.principalAmount));
    loadError = null;
    value = List.unmodifiable([debt, ...value.where((item) => item.id != debt.id)]);
  }

  Future<void> recordRepayment(
    String debtId,
    double amount, {
    DateTime? date,
    String note = '',
  }) async {
    await ready;
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    final index = value.indexWhere((debt) => debt.id == debtId);
    if (index == -1) throw StateError('Debt $debtId was not found.');
    final current = value[index];
    if (current.isSettled || current.remainingAmount <= 0) {
      throw StateError('Debt $debtId is already settled.');
    }
    if (amount > current.remainingAmount) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Outstanding balance is ₹${current.remainingAmount.toStringAsFixed(2)}.',
      );
    }

    final repayment = DebtRepaymentEntity(
      id: '${DateTime.now().microsecondsSinceEpoch}-$debtId',
      debtId: debtId,
      amount: amount,
      date: date ?? DateTime.now(),
      note: note,
    );
    await _repository.recordRepayment(repayment);

    final repaid = current.repaidAmount + amount;
    final updated = current.copyWith(
      repaidAmount: repaid,
      isSettled: current.principalAmount - repaid <= 0.000001,
    );
    final debts = List<FriendDebtEntity>.from(value);
    debts[index] = updated;
    loadError = null;
    value = List.unmodifiable(debts);
  }

  Future<List<DebtRepaymentEntity>> loadRepaymentHistory(String debtId) async {
    await ready;
    return _repository.loadRepayments(debtId);
  }

  Future<void> toggleSettleDebt(String id) async {
    await ready;
    final index = value.indexWhere((item) => item.id == id);
    if (index == -1 || value[index].isSettled) return;
    final debt = value[index];
    if (debt.remainingAmount <= 0) return;
    await recordRepayment(id, debt.remainingAmount, note: 'Settled in full');
  }

  Future<void> deleteDebt(String id) async {
    await ready;
    await _repository.deleteDebt(id);
    loadError = null;
    value = List.unmodifiable(value.where((debt) => debt.id != id));
  }

  double get totalLent => value
      .where((debt) => !debt.isSettled && debt.isLent)
      .fold<double>(0, (sum, debt) => sum + debt.remainingAmount);

  double get totalBorrowed => value
      .where((debt) => !debt.isSettled && debt.isBorrowed)
      .fold<double>(0, (sum, debt) => sum + debt.remainingAmount);

  double get netBalance => totalLent - totalBorrowed;
}

class DebtsProvider extends InheritedNotifier<DebtsState> {
  const DebtsProvider({
    super.key,
    required DebtsState super.notifier,
    required super.child,
  });

  static DebtsState of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<DebtsProvider>();
    assert(provider != null, 'No DebtsProvider found in context');
    return provider!.notifier!;
  }
}
