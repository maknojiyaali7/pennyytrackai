import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/transactions_state.dart';
import 'package:pennyytrackai/data/transaction_repository.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

class InMemoryTransactionRepository extends TransactionRepository {
  final Map<String, TransactionEntity> _db = {};
  bool failWrites = false;

  @override
  Future<List<TransactionEntity>> getAll() async {
    final list = _db.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  @override
  Future<String> insert(TransactionEntity entity) async {
    if (failWrites) throw StateError('DB Insert Failed');
    _db[entity.id] = entity;
    return entity.id;
  }

  @override
  Future<void> update(String id, TransactionEntity updates) async {
    if (failWrites) throw StateError('DB Update Failed');
    if (!_db.containsKey(id)) {
      throw StateError('Transaction $id not found');
    }
    _db[id] = updates;
  }

  @override
  Future<void> delete(String id) async {
    if (failWrites) throw StateError('DB Delete Failed');
    _db.remove(id);
  }
}

void main() {
  group('Phase 1 - Transaction Management Scenarios', () {
    late InMemoryTransactionRepository repo;
    late TransactionsState state;

    setUp(() async {
      repo = InMemoryTransactionRepository();
      state = TransactionsState(repo);
      await state.ready;
    });

    tearDown(() {
      state.dispose();
    });

    test('A. Add Expense: ₹500 grocery expense appears immediately & persists across restart', () async {
      final expense = TransactionEntity(
        id: 'tx-groc-500',
        timestamp: DateTime(2026, 12, 9, 10, 0),
        amount: -500.0,
        categoryName: 'Groceries',
        categoryId: categoryIdForCategory('Groceries'),
        notes: 'Grocery store purchase',
        paymentMethod: 'UPI',
      );

      await state.addTransaction(expense);

      expect(state.value.length, 1);
      expect(state.value.first.id, 'tx-groc-500');
      expect(state.value.first.amount, -500.0);
      expect(state.value.first.isExpense, isTrue);

      // Simulate App Restart by creating a new TransactionsState from same repo
      final restartedState = TransactionsState(repo);
      await restartedState.ready;

      expect(restartedState.value.length, 1);
      expect(restartedState.value.first.amount, -500.0);
      expect(restartedState.value.first.categoryName, 'Groceries');
      restartedState.dispose();
    });

    test('B. Add Income: ₹10,000 salary income classified as income, not expense', () async {
      final income = TransactionEntity(
        id: 'tx-inc-10000',
        timestamp: DateTime(2026, 12, 1, 9, 0),
        amount: 10000.0,
        categoryName: 'Salary',
        categoryId: categoryIdForCategory('Salary'),
        notes: 'Monthly Salary',
        paymentMethod: 'Bank Transfer',
      );

      await state.addTransaction(income);

      expect(state.value.length, 1);
      expect(state.value.first.isIncome, isTrue);
      expect(state.value.first.isExpense, isFalse);
      expect(state.totalIncome, 10000.0);
      expect(state.totalExpense, 0.0);
      expect(state.totalBalance, 10000.0);
    });

    test('C. Edit Transaction: amount ₹500 to ₹750, category, desc, payment method (no duplicate)', () async {
      final initial = TransactionEntity(
        id: 'tx-edit-1',
        timestamp: DateTime(2026, 12, 5),
        amount: -500.0,
        categoryName: 'Groceries',
        categoryId: categoryIdForCategory('Groceries'),
        notes: 'Vegetables',
        paymentMethod: 'Cash',
      );
      await state.addTransaction(initial);

      final updated = initial.copyWith(
        amount: -750.0,
        categoryName: 'Dining Out',
        categoryId: categoryIdForCategory('Dining Out'),
        notes: 'Dinner with friends',
        paymentMethod: 'Card',
      );

      await state.updateTransaction(updated);

      expect(state.value.length, 1); // Must NOT duplicate
      final current = state.value.first;
      expect(current.id, 'tx-edit-1');
      expect(current.amount, -750.0);
      expect(current.categoryName, 'Dining Out');
      expect(current.notes, 'Dinner with friends');
      expect(current.paymentMethod, 'Card');
    });

    test('D. Delete Transaction: disappears and remains deleted after restart', () async {
      final tx = TransactionEntity(
        id: 'tx-del-1',
        timestamp: DateTime(2026, 12, 5),
        amount: -300.0,
        categoryName: 'Shopping',
        categoryId: categoryIdForCategory('Shopping'),
      );
      await state.addTransaction(tx);
      expect(state.value.length, 1);

      await state.deleteTransaction('tx-del-1');
      expect(state.value, isEmpty);

      final restartedState = TransactionsState(repo);
      await restartedState.ready;
      expect(restartedState.value, isEmpty);
      restartedState.dispose();
    });

    test('E. Transaction Classification: signed amount takes precedence over category name text', () async {
      final trickExpense = TransactionEntity(
        id: 'tx-trick-1',
        timestamp: DateTime(2026, 12, 5),
        amount: -1500.0,
        categoryName: 'Rental Income Taxes', // Contains word "Income"
        categoryId: categoryIdForCategory('Rental Income Taxes'),
      );

      final trickIncome = TransactionEntity(
        id: 'tx-trick-2',
        timestamp: DateTime(2026, 12, 5),
        amount: 2500.0,
        categoryName: 'Shopping Refund Expense', // Contains word "Expense"
        categoryId: categoryIdForCategory('Shopping Refund Expense'),
      );

      await state.addTransaction(trickExpense);
      await state.addTransaction(trickIncome);

      expect(trickExpense.isExpense, isTrue);
      expect(trickExpense.isIncome, isFalse);

      expect(trickIncome.isIncome, isTrue);
      expect(trickIncome.isExpense, isFalse);

      expect(state.totalIncome, 2500.0);
      expect(state.totalExpense, 1500.0);
    });

    test('F. Error Handling: simulated DB write failure preserves state and throws', () async {
      repo.failWrites = true;

      final tx = TransactionEntity(
        id: 'tx-fail-1',
        timestamp: DateTime(2026, 12, 5),
        amount: -100.0,
        categoryName: 'Transport',
        categoryId: categoryIdForCategory('Transport'),
      );

      await expectLater(state.addTransaction(tx), throwsA(isA<StateError>()));

      expect(state.value, isEmpty);
    });
  });
}
