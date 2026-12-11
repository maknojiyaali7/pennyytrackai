import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/debts_state.dart';
import 'package:pennyytrackai/data/debt_repository.dart';
import 'package:pennyytrackai/features/debts/domain/entities/debt_repayment_entity.dart';
import 'package:pennyytrackai/features/debts/domain/entities/friend_debt_entity.dart';

class InMemoryDebtStore implements DebtStore {
  final Map<String, FriendDebtEntity> _debts = {};
  final Map<String, List<DebtRepaymentEntity>> _repayments = {};
  bool failWrites = false;

  @override
  Future<List<FriendDebtEntity>> loadDebts() async {
    return _debts.values.toList();
  }

  @override
  Future<void> saveDebt(FriendDebtEntity debt) async {
    if (failWrites) throw StateError('DB Save Failed');
    _debts[debt.id] = debt;
  }

  @override
  Future<void> recordRepayment(DebtRepaymentEntity repayment) async {
    if (failWrites) throw StateError('DB Repayment Failed');
    final current = _debts[repayment.debtId];
    if (current == null) throw StateError('Debt not found');
    final newRepaid = current.repaidAmount + repayment.amount;
    _debts[repayment.debtId] = current.copyWith(
      repaidAmount: newRepaid,
      isSettled: current.principalAmount - newRepaid <= 0.000001,
    );
    _repayments.putIfAbsent(repayment.debtId, () => []).add(repayment);
  }

  @override
  Future<List<DebtRepaymentEntity>> loadRepayments(String debtId) async {
    return List.of(_repayments[debtId] ?? []);
  }

  @override
  Future<void> deleteDebt(String debtId) async {
    if (failWrites) throw StateError('DB Delete Failed');
    _debts.remove(debtId);
    _repayments.remove(debtId);
  }
}

void main() {
  group('Phase 1 - Debt Management Scenarios', () {
    late InMemoryDebtStore store;
    late DebtsState state;

    setUp(() async {
      store = InMemoryDebtStore();
      state = DebtsState(repository: store);
      await state.ready;
    });

    tearDown(() {
      state.dispose();
    });

    test('A. Money Lent: Amit owes ₹10,000 -> principal ₹10,000, outstanding ₹10,000', () async {
      final debt = FriendDebtEntity(
        id: 'debt-amit',
        friendName: 'Amit',
        amount: 10000.0,
        description: 'Dinner & Movies',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );

      await state.addDebt(debt);

      expect(state.value.length, 1);
      final item = state.value.first;
      expect(item.friendName, 'Amit');
      expect(item.principalAmount, 10000.0);
      expect(item.remainingAmount, 10000.0);
      expect(state.totalLent, 10000.0);
      expect(state.totalBorrowed, 0.0);
    });

    test('B & C. Partial Repayments: ₹3,000 then ₹2,000 -> remaining ₹5,000', () async {
      final debt = FriendDebtEntity(
        id: 'debt-amit',
        friendName: 'Amit',
        amount: 10000.0,
        description: 'Dinner & Movies',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );
      await state.addDebt(debt);

      await state.recordRepayment('debt-amit', 3000.0, note: 'Part 1');
      expect(state.value.first.remainingAmount, 7000.0);
      expect(state.totalLent, 7000.0);

      await state.recordRepayment('debt-amit', 2000.0, note: 'Part 2');
      expect(state.value.first.remainingAmount, 5000.0);
      expect(state.totalLent, 5000.0);
    });

    test('D. Repayment History: both repayments separately recorded with dates/notes', () async {
      final debt = FriendDebtEntity(
        id: 'debt-amit',
        friendName: 'Amit',
        amount: 10000.0,
        description: 'Dinner & Movies',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );
      await state.addDebt(debt);

      await state.recordRepayment('debt-amit', 3000.0, date: DateTime(2026, 12, 3), note: 'Part 1');
      await state.recordRepayment('debt-amit', 2000.0, date: DateTime(2026, 12, 5), note: 'Part 2');

      final history = await state.loadRepaymentHistory('debt-amit');
      expect(history.length, 2);
      expect(history[0].amount, 3000.0);
      expect(history[0].note, 'Part 1');
      expect(history[1].amount, 2000.0);
      expect(history[1].note, 'Part 2');
    });

    test('E. Full Settlement: repaying remaining ₹5,000 marks debt settled and outstanding zero', () async {
      final debt = FriendDebtEntity(
        id: 'debt-settle',
        friendName: 'Amit',
        amount: 10000.0,
        repaidAmount: 5000.0,
        description: 'Dinner & Movies',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );
      await state.addDebt(debt);

      await state.recordRepayment('debt-settle', 5000.0, note: 'Final settlement');

      final item = state.value.first;
      expect(item.isSettled, isTrue);
      expect(item.remainingAmount, 0.0);
      expect(state.totalLent, 0.0); // Settled debt excluded from totalLent
    });

    test('F. Borrowed Money: ₹8,000 borrowed -> principal & balance correct, lent & borrowed isolated', () async {
      final borrowed = FriendDebtEntity(
        id: 'debt-borrowed',
        friendName: 'Rahul',
        amount: 8000.0,
        description: 'Emergency Loan',
        date: DateTime(2026, 12, 2),
        type: DebtType.borrowed,
      );
      await state.addDebt(borrowed);

      expect(state.totalBorrowed, 8000.0);
      expect(state.totalLent, 0.0);
      expect(state.netBalance, -8000.0);
    });

    test('G. Validation: rejects zero/negative repayments, overpayments, and settled debt repayments', () async {
      final debt = FriendDebtEntity(
        id: 'debt-val',
        friendName: 'Priya',
        amount: 5000.0,
        description: 'Shopping',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );
      await state.addDebt(debt);

      await expectLater(state.recordRepayment('debt-val', 0.0), throwsA(isA<ArgumentError>()));
      await expectLater(state.recordRepayment('debt-val', -100.0), throwsA(isA<ArgumentError>()));
      await expectLater(state.recordRepayment('debt-val', 6000.0), throwsA(isA<ArgumentError>()));

      // Settle
      await state.recordRepayment('debt-val', 5000.0);
      await expectLater(state.recordRepayment('debt-val', 100.0), throwsA(isA<StateError>()));
    });

    test('H. Persistence: debts and repayments persist across restarts', () async {
      final debt = FriendDebtEntity(
        id: 'debt-p',
        friendName: 'Suresh',
        amount: 4000.0,
        description: 'Travel expense',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );
      await state.addDebt(debt);
      await state.recordRepayment('debt-p', 1500.0, note: 'Advance repayment');

      final restarted = DebtsState(repository: store);
      await restarted.ready;

      expect(restarted.value.first.remainingAmount, 2500.0);
      expect(restarted.totalLent, 2500.0);
      final history = await restarted.loadRepaymentHistory('debt-p');
      expect(history.length, 1);
      expect(history.first.amount, 1500.0);
      restarted.dispose();
    });
  });
}
