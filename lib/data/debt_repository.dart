import '../features/debts/domain/entities/debt_repayment_entity.dart';
import '../features/debts/domain/entities/friend_debt_entity.dart';
import 'dao.dart';

abstract interface class DebtStore {
  Future<List<FriendDebtEntity>> loadDebts();
  Future<void> saveDebt(FriendDebtEntity debt);
  Future<void> recordRepayment(DebtRepaymentEntity repayment);
  Future<List<DebtRepaymentEntity>> loadRepayments(String debtId);
  Future<void> deleteDebt(String debtId);
}

class DebtRepository implements DebtStore {
  const DebtRepository();

  @override
  Future<List<FriendDebtEntity>> loadDebts() async {
    final database = await MyDatabase.db;
    final rows = await database.rawQuery('''
      SELECT debts.*,
        COALESCE(SUM(debt_repayments.amount), 0) AS repaid_amount
      FROM debts
      LEFT JOIN debt_repayments ON debt_repayments.debt_id = debts.id
      GROUP BY debts.id
      ORDER BY debts.date DESC
    ''');

    return rows.map((row) {
      final typeValue = row['type']?.toString();
      final type = DebtType.values.firstWhere(
        (item) => item.name == typeValue,
        orElse: () => ((row['amount'] as num).toDouble() < 0)
            ? DebtType.borrowed
            : DebtType.lent,
      );
      final principal = (row['amount'] as num).toDouble().abs();
      final repaid = (row['repaid_amount'] as num).toDouble();
      return FriendDebtEntity(
        id: row['id'] as String,
        friendName: row['friend_name']?.toString() ?? '',
        amount: principal,
        repaidAmount: repaid,
        description: row['description']?.toString() ?? '',
        date: DateTime.parse(row['date'] as String),
        isSettled: (row['is_settled'] as num?)?.toInt() == 1 ||
            repaid >= principal,
        type: type,
      );
    }).toList();
  }

  @override
  Future<void> saveDebt(FriendDebtEntity debt) async {
    final database = await MyDatabase.db;
    await database.insert('debts', {
      'id': debt.id,
      'friend_name': debt.friendName,
      'amount': debt.principalAmount,
      'description': debt.description,
      'date': debt.date.toIso8601String(),
      'is_settled': debt.isSettled ? 1 : 0,
      'type': debt.type.name,
    });
  }

  @override
  Future<void> recordRepayment(DebtRepaymentEntity repayment) async {
    if (!repayment.amount.isFinite || repayment.amount <= 0) {
      throw ArgumentError.value(repayment.amount, 'repayment.amount');
    }
    final database = await MyDatabase.db;
    await database.transaction((txn) async {
      final debts = await txn.query(
        'debts',
        columns: ['amount', 'is_settled'],
        where: 'id = ?',
        whereArgs: [repayment.debtId],
        limit: 1,
      );
      if (debts.isEmpty) {
        throw StateError('Debt ${repayment.debtId} was not found.');
      }
      if ((debts.first['is_settled'] as num?)?.toInt() == 1) {
        throw StateError('Debt ${repayment.debtId} is already settled.');
      }
      final principal = (debts.first['amount'] as num).toDouble().abs();
      final totals = await txn.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) AS repaid FROM debt_repayments WHERE debt_id = ?',
        [repayment.debtId],
      );
      final alreadyRepaid = (totals.first['repaid'] as num).toDouble();
      final remaining = (principal - alreadyRepaid).clamp(0.0, principal);
      if (repayment.amount > remaining) {
        throw ArgumentError.value(
          repayment.amount,
          'repayment.amount',
          'Cannot repay more than the outstanding balance of $remaining.',
        );
      }

      await txn.insert('debt_repayments', {
        'id': repayment.id,
        'debt_id': repayment.debtId,
        'amount': repayment.amount,
        'date': repayment.date.toIso8601String(),
        'note': repayment.note,
      });
      final newBalance = remaining - repayment.amount;
      if (newBalance <= 0.000001) {
        await txn.update(
          'debts',
          {'is_settled': 1},
          where: 'id = ?',
          whereArgs: [repayment.debtId],
        );
      }
    });
  }

  @override
  Future<List<DebtRepaymentEntity>> loadRepayments(String debtId) async {
    final database = await MyDatabase.db;
    final rows = await database.query(
      'debt_repayments',
      where: 'debt_id = ?',
      whereArgs: [debtId],
      orderBy: 'date DESC, rowid DESC',
    );
    return rows.map((row) => DebtRepaymentEntity(
      id: row['id'] as String,
      debtId: row['debt_id'] as String,
      amount: (row['amount'] as num).toDouble(),
      date: DateTime.parse(row['date'] as String),
      note: row['note']?.toString() ?? '',
    )).toList();
  }

  @override
  Future<void> deleteDebt(String debtId) async {
    final database = await MyDatabase.db;
    await database.transaction((txn) async {
      await txn.delete(
        'debt_repayments',
        where: 'debt_id = ?',
        whereArgs: [debtId],
      );
      await txn.delete('debts', where: 'id = ?', whereArgs: [debtId]);
    });
  }
}
