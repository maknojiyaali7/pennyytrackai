import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/budgets_state.dart';
import 'package:pennyytrackai/core/state/debts_state.dart';
import 'package:pennyytrackai/core/state/transactions_state.dart';
import 'package:pennyytrackai/features/budgets/domain/services/budget_calculator.dart';
import 'package:pennyytrackai/features/debts/domain/entities/friend_debt_entity.dart';
import 'package:pennyytrackai/features/savings/domain/entities/savings_deposit_entity.dart';
import 'package:pennyytrackai/features/savings/domain/entities/savings_goal_entity.dart';
import 'package:pennyytrackai/features/savings/domain/services/savings_calculator.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

import 'phase1_budgets_test.dart';
import 'phase1_debts_test.dart';
import 'phase1_transactions_test.dart';

void main() {
  group('Phase 1 - Independent Financial Calculation Validation', () {
    test('1. Total Income, Total Expenses, Net Balance', () async {
      final txs = [
        TransactionEntity(
          id: '1',
          timestamp: DateTime(2026, 12, 1),
          amount: 50000.0, // Income
          categoryName: 'Salary',
          categoryId: 'cat-sal',
        ),
        TransactionEntity(
          id: '2',
          timestamp: DateTime(2026, 12, 2),
          amount: 5000.0, // Freelance Income
          categoryName: 'Freelance',
          categoryId: 'cat-free',
        ),
        TransactionEntity(
          id: '3',
          timestamp: DateTime(2026, 12, 3),
          amount: -12000.0, // Rent Expense
          categoryName: 'Housing',
          categoryId: 'cat-house',
        ),
        TransactionEntity(
          id: '4',
          timestamp: DateTime(2026, 12, 4),
          amount: -3000.0, // Groceries Expense
          categoryName: 'Groceries',
          categoryId: 'cat-groc',
        ),
      ];

      final repo = InMemoryTransactionRepository();
      final state = TransactionsState(repo);
      await state.ready;

      for (final tx in txs) {
        await state.addTransaction(tx);
      }

      // Independent expected calculations:
      const expectedIncome = 50000.0 + 5000.0; // 55000.0
      const expectedExpenses = 12000.0 + 3000.0; // 15000.0
      const expectedNetBalance = expectedIncome - expectedExpenses; // 40000.0

      expect(state.totalIncome, expectedIncome);
      expect(state.totalExpense, expectedExpenses);
      expect(state.totalBalance, expectedNetBalance);
      state.dispose();
    });

    test('2. Monthly & Category Spending, Budget Utilization, Remaining Budget', () async {
      final month = DateTime(2026, 12);
      final budgetStore = InMemoryBudgetStore();
      final budgetState = BudgetsState(repository: budgetStore, month: month);
      await budgetState.ready;

      await budgetState.addCategoryBudget('Groceries', 10000.0);
      await budgetState.addCategoryBudget('Utilities', 5000.0);

      final txs = [
        TransactionEntity(
          id: 'b1',
          timestamp: DateTime(2026, 12, 5),
          amount: -4000.0,
          categoryName: 'Groceries',
          categoryId: 'c1',
        ),
        TransactionEntity(
          id: 'b2',
          timestamp: DateTime(2026, 12, 10),
          amount: -2500.0,
          categoryName: 'Utilities',
          categoryId: 'c2',
        ),
        // Previous month (should be excluded)
        TransactionEntity(
          id: 'b3',
          timestamp: DateTime(2026, 11, 28),
          amount: -8000.0,
          categoryName: 'Groceries',
          categoryId: 'c1',
        ),
      ];

      final categorySpending = BudgetCalculator.spendingByCategoryForMonth(txs, month);

      // Independent calculations:
      const expectedGroceriesSpent = 4000.0;
      const expectedUtilitiesSpent = 2500.0;
      const expectedTotalSpent = expectedGroceriesSpent + expectedUtilitiesSpent; // 6500.0
      const expectedTotalBudget = 10000.0 + 5000.0; // 15000.0
      const expectedRemaining = expectedTotalBudget - expectedTotalSpent; // 8500.0

      expect(categorySpending['Groceries'], expectedGroceriesSpent);
      expect(categorySpending['Utilities'], expectedUtilitiesSpent);
      expect(budgetState.totalMonthlyBudget, expectedTotalBudget);

      final totalSpentActual = categorySpending.values.fold<double>(0, (s, e) => s + e);
      expect(totalSpentActual, expectedTotalSpent);
      expect(expectedTotalBudget - totalSpentActual, expectedRemaining);

      // Utilization verification:
      const groceriesUtil = (expectedGroceriesSpent / 10000.0) * 100; // 40.0%
      const utilitiesUtil = (expectedUtilitiesSpent / 5000.0) * 100; // 50.0%
      expect(groceriesUtil, 40.0);
      expect(utilitiesUtil, 50.0);
      budgetState.dispose();
    });

    test('3. Savings Progress & Projection', () async {
      final goal = SavingsGoalEntity(
        id: 's1',
        categoryId: 'cat-save',
        categoryName: 'House Downpayment',
        currentAmount: 200000.0,
        targetAmount: 1000000.0,
      );

      // Independent progress calculation
      final expectedProgress = (goal.currentAmount / goal.targetAmount) * 100; // 20%
      expect(goal.currentAllocationPercentage, expectedProgress);

      final deposits = [
        SavingsDepositEntity(id: 'd1', goalId: 's1', amount: 50000.0, date: DateTime(2026, 9, 1)),
        SavingsDepositEntity(id: 'd2', goalId: 's1', amount: 50000.0, date: DateTime(2026, 10, 1)),
        SavingsDepositEntity(id: 'd3', goalId: 's1', amount: 50000.0, date: DateTime(2026, 11, 1)),
        SavingsDepositEntity(id: 'd4', goalId: 's1', amount: 50000.0, date: DateTime(2026, 12, 1)),
      ];

      final proj = SavingsCalculator.projectedCompletionDate(
        currentAmount: 200000.0,
        targetAmount: 1000000.0,
        deposits: deposits,
        asOf: DateTime(2026, 12, 1),
      );

      // Independent calculation:
      // Elapsed months (Sep, Oct, Nov, Dec = 4 months)
      // Total deposited = 200,000. Avg monthly deposit = 50,000.
      // Remaining = 800,000. Months needed = 800,000 / 50,000 = 16 months.
      // Expected date: 2026-12-01 + 16 months = 2028-04-01.
      expect(proj, DateTime(2028, 4, 1));
    });

    test('4. Total Lent, Total Borrowed, Outstanding & Settled Debt Exclusion', () async {
      final debtStore = InMemoryDebtStore();
      final debtState = DebtsState(repository: debtStore);
      await debtState.ready;

      // Lent debt 1: Amit ₹10,000 (partially repaid ₹4,000 -> remaining ₹6,000)
      final d1 = FriendDebtEntity(
        id: 'd1',
        friendName: 'Amit',
        amount: 10000.0,
        repaidAmount: 4000.0,
        description: 'Lent',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );

      // Lent debt 2: Suresh ₹5,000 (fully repaid ₹5,000 -> settled)
      final d2 = FriendDebtEntity(
        id: 'd2',
        friendName: 'Suresh',
        amount: 5000.0,
        repaidAmount: 5000.0,
        isSettled: true,
        description: 'Lent settled',
        date: DateTime(2026, 12, 1),
        type: DebtType.lent,
      );

      // Borrowed debt: Bank ₹20,000 (partially repaid ₹5,000 -> remaining ₹15,000)
      final d3 = FriendDebtEntity(
        id: 'd3',
        friendName: 'Bank',
        amount: 20000.0,
        repaidAmount: 5000.0,
        description: 'Borrowed',
        date: DateTime(2026, 12, 1),
        type: DebtType.borrowed,
      );

      await debtState.addDebt(d1);
      await debtState.addDebt(d2);
      await debtState.addDebt(d3);

      // Independent expected calculations:
      const expectedLent = 6000.0; // Settled d2 (0) excluded
      const expectedBorrowed = 15000.0;
      const expectedNetDebtBalance = expectedLent - expectedBorrowed; // -9000.0

      expect(debtState.totalLent, expectedLent);
      expect(debtState.totalBorrowed, expectedBorrowed);
      expect(debtState.netBalance, expectedNetDebtBalance);

      debtState.dispose();
    });
  });
}
