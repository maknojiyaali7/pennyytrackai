import 'package:flutter/material.dart';
import '../../data/transaction_repository.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';

class TransactionsState extends ValueNotifier<List<TransactionEntity>> {
  final TransactionRepository _repository;
  Object? loadError;
  bool isLoading = true;
  late Future<void> ready;

  TransactionsState([TransactionRepository? repository])
      : _repository = repository ?? TransactionRepository(),
        super([]) {
    ready = loadTransactions();
  }

  Future<void> loadTransactions() {
    final future = _loadTransactions();
    ready = future;
    return future;
  }

  Future<void> _loadTransactions() async {
    isLoading = true;
    loadError = null;
    try {
      final transactions = await _repository.getAll();
      value = List.unmodifiable(transactions);
    } catch (error) {
      loadError = error;
      debugPrint('Error loading transactions: $error');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionEntity transaction) async {
    await ready;
    // Persist first so a failed write cannot create a phantom UI transaction.
    await _repository.insert(transaction);
    final currentList = List<TransactionEntity>.from(value);
    currentList.removeWhere((item) => item.id == transaction.id);
    currentList.insert(0, transaction);
    value = List.unmodifiable(currentList);
  }

  Future<void> updateTransaction(TransactionEntity transaction) async {
    await ready;
    await _repository.update(transaction.id, transaction);
    final currentList = List<TransactionEntity>.from(value);
    final index = currentList.indexWhere((item) => item.id == transaction.id);
    if (index != -1) {
      currentList[index] = transaction;
      value = List.unmodifiable(currentList);
    }
  }

  Future<void> deleteTransaction(String id) async {
    await ready;
    await _repository.delete(id);
    final currentList = List<TransactionEntity>.from(value)
      ..removeWhere((item) => item.id == id);
    value = List.unmodifiable(currentList);
  }

  double get totalBalance =>
      value.fold<double>(0.0, (sum, transaction) => sum + transaction.amount);

  double get totalIncome => value
      .where((transaction) => transaction.isIncome)
      .fold<double>(0.0, (sum, transaction) => sum + transaction.amount);

  double get totalExpense => value
      .where((transaction) => transaction.isExpense)
      .fold<double>(0.0, (sum, transaction) => sum + transaction.amount.abs());
}

class TransactionsProvider extends InheritedNotifier<TransactionsState> {
  const TransactionsProvider({
    super.key,
    required TransactionsState super.notifier,
    required super.child,
  });

  static TransactionsState of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<TransactionsProvider>();
    assert(provider != null, 'No TransactionsProvider found in context');
    return provider!.notifier!;
  }
}
