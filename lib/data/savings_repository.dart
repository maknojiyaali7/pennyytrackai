import '../features/savings/domain/entities/savings_deposit_entity.dart';
import '../features/savings/domain/entities/savings_goal_entity.dart';
import 'dao.dart';

abstract interface class SavingsStore {
  Future<List<SavingsGoalEntity>> loadGoals();
  Future<void> saveGoal(SavingsGoalEntity goal);
  Future<void> recordDeposit({
    required SavingsGoalEntity updatedGoal,
    required SavingsDepositEntity deposit,
  });
  Future<List<SavingsDepositEntity>> loadDeposits(String goalId);
  Future<void> deleteGoal(String goalId);
}

class SavingsRepository implements SavingsStore {
  const SavingsRepository();

  @override
  Future<List<SavingsGoalEntity>> loadGoals() async {
    final database = await MyDatabase.db;
    final rows = await database.query(
      'savings_goals',
      where: 'goal_uid IS NOT NULL',
      orderBy: 'id DESC',
    );
    return rows.map((row) {
      return SavingsGoalEntity(
        id: row['goal_uid'] as String,
        categoryId: row['category_id']?.toString() ?? '',
        categoryName: row['category_name']?.toString() ?? 'Savings',
        currentAmount: (row['current_amount'] as num?)?.toDouble() ?? 0,
        targetAmount: (row['target_amount'] as num?)?.toDouble() ?? 0,
        targetAllocationPercentage:
            (row['target_allocation_percentage'] as num?)?.toDouble() ?? 0,
        projectedCompletionDate: row['projected_completion_date'] == null
            ? null
            : DateTime.tryParse(row['projected_completion_date'].toString()),
        status: SavingsGoalStatus.values.firstWhere(
          (status) => status.name == row['status'],
          orElse: () => SavingsGoalStatus.active,
        ),
      );
    }).toList();
  }

  @override
  Future<void> saveGoal(SavingsGoalEntity goal) async {
    final database = await MyDatabase.db;
    final values = _goalValues(goal);
    final existing = await database.query(
      'savings_goals',
      columns: ['id'],
      where: 'goal_uid = ?',
      whereArgs: [goal.id],
      limit: 1,
    );
    if (existing.isEmpty) {
      await database.insert('savings_goals', values);
    } else {
      await database.update(
        'savings_goals',
        values,
        where: 'goal_uid = ?',
        whereArgs: [goal.id],
      );
    }
  }

  @override
  Future<void> recordDeposit({
    required SavingsGoalEntity updatedGoal,
    required SavingsDepositEntity deposit,
  }) async {
    if (!deposit.amount.isFinite || deposit.amount <= 0) {
      throw ArgumentError.value(deposit.amount, 'deposit.amount');
    }
    final database = await MyDatabase.db;
    await database.transaction((txn) async {
      final existing = await txn.query(
        'savings_goals',
        columns: ['goal_uid'],
        where: 'goal_uid = ?',
        whereArgs: [updatedGoal.id],
        limit: 1,
      );
      if (existing.isEmpty) {
        throw StateError('Savings goal ${updatedGoal.id} was not found.');
      }

      await txn.insert('savings_deposits', {
        'id': deposit.id,
        'goal_id': deposit.goalId,
        'amount': deposit.amount,
        'date': deposit.date.toIso8601String(),
        'note': deposit.note,
      });
      await txn.update(
        'savings_goals',
        _goalValues(updatedGoal),
        where: 'goal_uid = ?',
        whereArgs: [updatedGoal.id],
      );
    });
  }

  @override
  Future<List<SavingsDepositEntity>> loadDeposits(String goalId) async {
    final database = await MyDatabase.db;
    final rows = await database.query(
      'savings_deposits',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'date DESC, rowid DESC',
    );
    return rows.map((row) => SavingsDepositEntity(
      id: row['id'] as String,
      goalId: row['goal_id'] as String,
      amount: (row['amount'] as num).toDouble(),
      date: DateTime.parse(row['date'] as String),
      note: row['note']?.toString() ?? '',
    )).toList();
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    final database = await MyDatabase.db;
    await database.transaction((txn) async {
      await txn.delete(
        'savings_deposits',
        where: 'goal_id = ?',
        whereArgs: [goalId],
      );
      await txn.delete(
        'savings_goals',
        where: 'goal_uid = ?',
        whereArgs: [goalId],
      );
    });
  }

  Map<String, dynamic> _goalValues(SavingsGoalEntity goal) => {
    'goal_uid': goal.id,
    'category_id': goal.categoryId,
    'category_name': goal.categoryName,
    'current_amount': goal.currentAmount,
    'target_amount': goal.targetAmount,
    'target_allocation_percentage': goal.targetAllocationPercentage,
    'projected_completion_date':
        goal.projectedCompletionDate?.toIso8601String(),
    'status': goal.status.name,
  };
}
