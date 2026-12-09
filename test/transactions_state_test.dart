import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/transactions_state.dart';
import 'package:pennyytrackai/data/transaction_repository.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

class FakeTransactionRepository extends TransactionRepository {
  final List<TransactionEntity> stored = [];
  bool failWrites = false;

  @override
  Future<List<TransactionEntity>> getAll() async => List.of(stored);

  @override
  Future<String> insert(TransactionEntity entity) async {
    if (failWrites) throw StateError('write failed');
    stored.removeWhere((item) => item.id == entity.id);
    stored.add(entity);
    return entity.id;
  }

  @override
  Future<void> update(String id, TransactionEntity entity) async {
    if (failWrites) throw StateError('write failed');
    final index = stored.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('not found');
    stored[index] = entity;
  }

  @override
  Future<void> delete(String id) async {
    if (failWrites) throw StateError('write failed');
    stored.removeWhere((item) => item.id == id);
  }
}

TransactionEntity transaction({
  String id = 'tx-1',
  double amount = -100,
  String category = 'Income',
}) {
  return TransactionEntity(
    id: id,
    timestamp: DateTime(2026, 12, 1),
    amount: amount,
    categoryName: category,
    categoryId: 'category-1',
  );
}

void main() {
  group('Transaction classification', () {
    test('uses the signed amount rather than category text', () {
      expect(transaction(amount: 100, category: 'Groceries').isIncome, isTrue);
      expect(transaction(amount: -100, category: 'Income').isExpense, isTrue);
      expect(transaction(amount: 0).isIncome, isFalse);
      expect(transaction(amount: 0).isExpense, isFalse);
    });
  });

  group('TransactionsState persistence ordering', () {
    late FakeTransactionRepository repository;
    late TransactionsState state;

    setUp(() {
      repository = FakeTransactionRepository();
      state = TransactionsState(repository);
    });

    tearDown(() => state.dispose());

    test('adds transaction after repository write succeeds', () async {
      await state.addTransaction(transaction());
      expect(state.value.map((item) => item.id), ['tx-1']);
      expect(repository.stored.map((item) => item.id), ['tx-1']);
    });

    test('does not show transaction when repository write fails', () async {
      repository.failWrites = true;
      await expectLater(state.addTransaction(transaction()), throwsStateError);
      expect(state.value, isEmpty);
      expect(repository.stored, isEmpty);
    });

    test('updates an existing transaction after repository write succeeds', () async {
      repository.stored.add(transaction());
      await state.loadTransactions();

      final updated = transaction(amount: -250).copyWith(notes: 'Updated expense');
      await state.updateTransaction(updated);

      expect(state.value.single.amount, -250);
      expect(state.value.single.notes, 'Updated expense');
      expect(repository.stored.single.amount, -250);
    });

    test('keeps existing transaction unchanged when update fails', () async {
      repository.stored.add(transaction());
      await state.loadTransactions();
      repository.failWrites = true;

      final updated = transaction(amount: -250);
      await expectLater(state.updateTransaction(updated), throwsStateError);

      expect(state.value.single.amount, -100);
      expect(repository.stored.single.amount, -100);
    });

    test('does not remove transaction when delete fails', () async {
      repository.stored.add(transaction());
      await state.loadTransactions();
      repository.failWrites = true;

      await expectLater(state.deleteTransaction('tx-1'), throwsStateError);
      expect(state.value.map((item) => item.id), ['tx-1']);
    });
  });
}
