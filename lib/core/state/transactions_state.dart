import 'package:flutter/material.dart';
import '../../data/transaction_repository.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';

class TransactionsState extends ValueNotifier<List<TransactionEntity>> {
  final TransactionRepository _repository;

  TransactionsState([TransactionRepository? repository])
      : _repository = repository ?? TransactionRepository(),
        super([]) {
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    try {
      final transactions = await _repository.getAll();
      value = List.unmodifiable(transactions);
    } catch (e) {
      debugPrint('Error loading transactions: $e');
    }
  }

  Future<void> addTransaction(TransactionEntity transaction) async {
    // 1. Update in-memory list immediately for instant UI response
    final currentList = List<TransactionEntity>.from(value);
    currentList.insert(0, transaction);
    value = List.unmodifiable(currentList);

    // 2. Persist to SQLite in background
    try {
      await _repository.insert(transaction);
    } catch (e) {
      debugPrint('Error persisting transaction to DB: $e');
    }
  }

  Future<void> updateTransaction(TransactionEntity transaction) async {
    // 1. Update in-memory list immediately
    final currentList = List<TransactionEntity>.from(value);
    final index = currentList.indexWhere((t) => t.id == transaction.id);
    if (index != -1) {
      currentList[index] = transaction;
      value = List.unmodifiable(currentList);
    }

    // 2. Persist update in background
    try {
      await _repository.update(transaction.id, transaction);
    } catch (e) {
      debugPrint('Error updating transaction in DB: $e');
    }
  }

  Future<void> deleteTransaction(String id) async {
    // 1. Update in-memory list immediately
    final currentList = List<TransactionEntity>.from(value);
    currentList.removeWhere((t) => t.id == id);
    value = List.unmodifiable(currentList);

    // 2. Delete from DB in background
    try {
      await _repository.delete(id);
    } catch (e) {
      debugPrint('Error deleting transaction from DB: $e');
    }
  }

  double get totalBalance => value.fold<double>(0.0, (sum, t) => sum + t.amount);
  double get totalIncome => value.where((t) => t.isIncome).fold<double>(0.0, (sum, t) => sum + t.amount);
  double get totalExpense => value.where((t) => t.isExpense).fold<double>(0.0, (sum, t) => sum + t.amount.abs());
}

/// Global InheritedNotifier Provider for direct UI reactivity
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
