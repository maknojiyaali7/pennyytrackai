import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/debts_state.dart';
import 'package:pennyytrackai/data/debt_repository.dart';
import 'package:pennyytrackai/features/debts/domain/entities/debt_repayment_entity.dart';
import 'package:pennyytrackai/features/debts/domain/entities/friend_debt_entity.dart';

class FakeDebtStore implements DebtStore {
  final List<FriendDebtEntity> debts = [];
  final Map<String, List<DebtRepaymentEntity>> repayments = {};
  bool failWrites = false;

  @override
  Future<List<FriendDebtEntity>> loadDebts() async => List.of(debts);

  @override
  Future<void> saveDebt(FriendDebtEntity debt) async {
    if (failWrites) throw StateError('save failed');
    debts.removeWhere((item) => item.id == debt.id);
    debts.add(debt);
  }

  @override
  Future<void> recordRepayment(DebtRepaymentEntity repayment) async {
    if (failWrites) throw StateError('repayment failed');
    final index = debts.indexWhere((debt) => debt.id == repayment.debtId);
    if (index == -1) throw StateError('debt not found');
    final current = debts[index];
    final repaid = current.repaidAmount + repayment.amount;
    if (repaid > current.principalAmount) {
      throw ArgumentError('overpayment');
    }
    debts[index] = current.copyWith(
      repaidAmount: repaid,
      isSettled: repaid >= current.principalAmount,
    );
    repayments.putIfAbsent(repayment.debtId, () => []).insert(0, repayment);
  }

  @override
  Future<List<DebtRepaymentEntity>> loadRepayments(String debtId) async =>
      List.of(repayments[debtId] ?? const []);

  @override
  Future<void> deleteDebt(String debtId) async {
    if (failWrites) throw StateError('delete failed');
    debts.removeWhere((debt) => debt.id == debtId);
    repayments.remove(debtId);
  }
}

FriendDebtEntity debt({
  double principal = 1000,
  double repaid = 0,
  DebtType type = DebtType.lent,
}) =>
    FriendDebtEntity(
      id: 'debt-1',
      friendName: 'Amit',
      amount: principal,
      repaidAmount: repaid,
      description: 'Dinner',
      date: DateTime(2026, 12, 1),
      type: type,
    );

void main() {
  group('DebtsState persistence and repayments', () {
    test('loads persisted debts', () async {
      final store = FakeDebtStore()..debts.add(debt(repaid: 200));
      final state = DebtsState(repository: store);

      await state.ready;

      expect(state.value.single.remainingAmount, 800);
      expect(state.totalLent, 800);
      state.dispose();
    });

    test('persists new debt with positive principal for either type', () async {
      final store = FakeDebtStore();
      final state = DebtsState(repository: store);
      await state.ready;

      await state.addDebt(debt(type: DebtType.borrowed));

      expect(store.debts.single.amount, 1000);
      expect(state.totalBorrowed, 1000);
      state.dispose();
    });

    test('supports partial repayments and keeps history', () async {
      final store = FakeDebtStore()..debts.add(debt());
      final state = DebtsState(repository: store);
      await state.ready;

      await state.recordRepayment(
        'debt-1',
        300,
        date: DateTime(2026, 12, 9),
        note: 'First installment',
      );

      expect(state.value.single.repaidAmount, 300);
      expect(state.value.single.remainingAmount, 700);
      expect(state.totalLent, 700);
      final history = await state.loadRepaymentHistory('debt-1');
      expect(history, hasLength(1));
      expect(history.single.note, 'First installment');
      state.dispose();
    });

    test('settles debt after full outstanding amount is repaid', () async {
      final store = FakeDebtStore()..debts.add(debt(repaid: 400));
      final state = DebtsState(repository: store);
      await state.ready;

      await state.toggleSettleDebt('debt-1');

      expect(state.value.single.isSettled, isTrue);
      expect(state.totalLent, 0);
      final history = await state.loadRepaymentHistory('debt-1');
      expect(history.single.amount, 600);
      state.dispose();
    });

    test('rejects repayment above outstanding balance', () async {
      final store = FakeDebtStore()..debts.add(debt(repaid: 800));
      final state = DebtsState(repository: store);
      await state.ready;

      await expectLater(
        state.recordRepayment('debt-1', 201),
        throwsA(isA<ArgumentError>()),
      );

      expect(state.value.single.remainingAmount, 200);
      state.dispose();
    });

    test('does not change state when repayment persistence fails', () async {
      final store = FakeDebtStore()
        ..debts.add(debt())
        ..failWrites = true;
      final state = DebtsState(repository: store);
      await state.ready;

      await expectLater(
        state.recordRepayment('debt-1', 100),
        throwsA(isA<StateError>()),
      );

      expect(state.value.single.remainingAmount, 1000);
      state.dispose();
    });
  });
}
