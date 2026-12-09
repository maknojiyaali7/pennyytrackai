import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/state/budgets_state.dart';
import '../../core/state/savings_state.dart';
import '../../core/state/transactions_state.dart';
import '../../data/repo_base.dart';
import '../savings/domain/entities/savings_deposit_entity.dart';
import '../savings/domain/entities/savings_goal_entity.dart';
import '../transactions/domain/entities/transaction_entity.dart';
import 'domain/entities/budget_entity.dart';
import 'domain/services/budget_calculator.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  void _showAddGoalBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const AddSavingsGoalBottomSheet(),
    );
  }

  void _showAddCategoryBudgetBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const AddCategoryBudgetBottomSheet(),
    );
  }

  void _showDepositBottomSheet(BuildContext context, SavingsGoalEntity goal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DepositMoneyBottomSheet(goal: goal),
    );
  }

  void _showEditCategoryBudgetBottomSheet(BuildContext context, String catName, double currentTarget) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => EditCategoryBudgetBottomSheet(categoryName: catName, currentTarget: currentTarget),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionsState = TransactionsProvider.of(context);
    final transactions = transactionsState.value;
    final budgetsState = BudgetsProvider.of(context);
    final categoryBudgetTargets = budgetsState.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Only expenses from the current calendar month count toward this month's limits.
    final categorySpentMap = BudgetCalculator.spendingByCategoryForMonth(
      transactions,
      DateTime.now(),
    );

    // Keep categories with expenses visible even when no spending limit is configured.
    final allBudgetCategoryNames = <String>{
      ...categoryBudgetTargets.keys,
      ...categorySpentMap.keys,
    };

    final budgetEntries = allBudgetCategoryNames.map((catName) {
      final hasBudget = categoryBudgetTargets.containsKey(catName);
      final targetAmount = categoryBudgetTargets[catName] ?? 0.0;
      final spent = categorySpentMap[catName] ?? 0.0;
      final utilPct = hasBudget && targetAmount > 0
          ? (spent / targetAmount) * 100
          : 0.0;

      return {
        'name': catName,
        'icon': Categories.categoryIcons[catName] ?? '📌',
        'target': targetAmount,
        'spent': spent,
        'utilPct': utilPct,
        'hasBudget': hasBudget,
      };
    }).toList();

    // Savings Goals State
    final savingsState = SavingsProvider.of(context);
    final savingsGoals = savingsState.value;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 110.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (budgetsState.isLoading) const LinearProgressIndicator(),
            if (budgetsState.loadError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Could not load saved budgets.',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: budgetsState.isLoading
                          ? null
                          : budgetsState.loadBudgets,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),

            // Overall Monthly Budget Summary Card
            _buildOverallBudgetSummaryCard(budgetEntries),
            const SizedBox(height: 24),

            // Header with Add Category Budget Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Category Monthly Budgets',
                  style: AppColors.getBoldTextStyle(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showAddCategoryBudgetBottomSheet(context),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: const Text('New Category'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (budgetEntries.isEmpty)
              _buildEmptyCategoryBudgetState(context)
            else
              ...budgetEntries.map((item) => _buildBudgetCard(context, item, budgetsState, isDark)),

            const SizedBox(height: 24),

            if (savingsState.isLoading) const LinearProgressIndicator(),
            if (savingsState.loadError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Could not load savings goals.',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: savingsState.isLoading ? null : savingsState.loadGoals,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),

            // Savings Goals Header & Add Goal Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Savings Goals',
                  style: AppColors.getBoldTextStyle(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showAddGoalBottomSheet(context),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: const Text('New Goal'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (savingsGoals.isEmpty)
              _buildEmptySavingsGoalCard(context)
            else
              ...savingsGoals.map((goal) => _buildSavingsGoalCard(context, goal, savingsState, isDark)),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallBudgetSummaryCard(List<Map<String, dynamic>> entries) {
    final totalBudget = entries.fold<double>(0, (sum, item) => sum + (item['target'] as double));
    final totalSpent = entries.fold<double>(0, (sum, item) => sum + (item['spent'] as double));
    final progress = totalBudget > 0
        ? (totalSpent / totalBudget).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Monthly Budget',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Icon(Icons.pie_chart_rounded, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₹${totalSpent.toStringAsFixed(0)} / ₹${totalBudget.toStringAsFixed(0)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress > 0.9 ? AppColors.expenseRed : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            totalBudget > 0
                ? '${(progress * 100).toStringAsFixed(0)}% used • ₹${(totalBudget - totalSpent).clamp(0, double.infinity).toStringAsFixed(0)} remaining'
                : 'No category limits configured yet',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetCard(BuildContext context, Map<String, dynamic> item, BudgetsState budgetsState, bool isDark) {
    final name = item['name'] as String;
    final icon = item['icon'] as String;
    final target = item['target'] as double;
    final spent = item['spent'] as double;
    final pct = item['utilPct'] as double;
    final hasBudget = item['hasBudget'] as bool;

    Color progressColor = Colors.green;
    BudgetStatus status = BudgetStatus.active;
    if (hasBudget && pct >= 100) {
      progressColor = AppColors.error;
      status = BudgetStatus.exceeded;
    } else if (hasBudget && pct >= 75) {
      progressColor = Colors.orange;
      status = BudgetStatus.warning;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkDividerColor : AppColors.lightDividerColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _showEditCategoryBudgetBottomSheet(context, name, target),
                          child: const Icon(Icons.edit_rounded, size: 16, color: AppColors.primary),
                        ),
                      ],
                    ),
                    Text(
                      hasBudget
                          ? '₹${spent.toStringAsFixed(0)} of ₹${target.toStringAsFixed(0)}'
                          : '₹${spent.toStringAsFixed(0)} spent • No limit set',
                      style: TextStyle(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasBudget)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: progressColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${pct.toStringAsFixed(0)}%',
                    style: TextStyle(color: progressColor, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                )
              else
                const Text(
                  'Unbudgeted',
                  style: TextStyle(fontSize: 11, color: AppColors.lightTextSecondary),
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.error),
                tooltip: 'Delete Category Budget',
                onPressed: () async {
                  try {
                    await budgetsState.deleteCategoryBudget(name);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Deleted budget category "$name"')),
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not delete budget: $error'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasBudget)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (pct / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: isDark ? AppColors.darkSurface : AppColors.surfaceVariant,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
          if (status == BudgetStatus.exceeded)
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text(
                '⚠️ Budget limit exceeded!',
                style: TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyCategoryBudgetState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: const Column(
        children: [
          Icon(Icons.pie_chart_outline_rounded, size: 48, color: AppColors.lightTextSecondary),
          SizedBox(height: 8),
          Text(
            'No category budgets set.\nTap "+ New Category" to create one or add expenses!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.lightTextSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySavingsGoalCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: const Column(
        children: [
          Icon(Icons.flag_outlined, size: 48, color: AppColors.lightTextSecondary),
          SizedBox(height: 8),
          Text(
            'No savings goals set.\nTap "+ New Goal" to create one!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.lightTextSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsGoalCard(BuildContext context, SavingsGoalEntity goal, SavingsState savingsState, bool isDark) {
    final progress = goal.targetAmount > 0
        ? (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0)
        : 0.0;
    final emoji = Categories.categoryIcons[goal.categoryName] ?? '🎯';
    final targetDate = goal.status == SavingsGoalStatus.completed
        ? 'Goal completed'
        : goal.projectedCompletionDate != null
            ? 'Target: ${goal.projectedCompletionDate!.month}/${goal.projectedCompletionDate!.year}'
            : 'Add deposits to estimate completion';

    return InkWell(
      onTap: () => _showDepositBottomSheet(context, goal),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.darkDividerColor : AppColors.lightDividerColor,
          ),
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 54,
                  height: 54,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 5,
                    backgroundColor: isDark ? AppColors.darkSurface : AppColors.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      goal.status == SavingsGoalStatus.completed ? Colors.green : AppColors.primary,
                    ),
                  ),
                ),
                Text(emoji, style: const TextStyle(fontSize: 22)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.categoryName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '₹${goal.currentAmount.toStringAsFixed(0)} / ₹${goal.targetAmount.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    targetDate,
                    style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: goal.status == SavingsGoalStatus.completed ? Colors.green : AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '+ Deposit',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AddCategoryBudgetBottomSheet extends StatefulWidget {
  const AddCategoryBudgetBottomSheet({super.key});

  @override
  State<AddCategoryBudgetBottomSheet> createState() => _AddCategoryBudgetBottomSheetState();
}

class _AddCategoryBudgetBottomSheetState extends State<AddCategoryBudgetBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final targetController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    nameController.dispose();
    targetController.dispose();
    super.dispose();
  }

  Future<void> _saveCategoryBudget() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    final name = nameController.text.trim();
    final target = double.tryParse(targetController.text) ?? 0.0;
    setState(() => _isSaving = true);

    try {
      await BudgetsProvider.of(context).addCategoryBudget(name, target);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added budget for "$name" (Limit: ₹${target.toStringAsFixed(0)})'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save budget: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 24,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('➕ Create New Budget Category', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Category Name',
                hintText: 'e.g. Cafes, Gym, Pet Care, Gaming',
                prefixIcon: Icon(Icons.category_rounded),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Enter category name' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: targetController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Monthly Budget Limit',
                prefixText: '₹ ',
                hintText: 'e.g. 5000',
                prefixIcon: Icon(Icons.attach_money_rounded),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Enter budget limit';
                final num = double.tryParse(val);
                if (num == null || num <= 0) return 'Enter valid limit > 0';
                return null;
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveCategoryBudget,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Category Budget', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditCategoryBudgetBottomSheet extends StatefulWidget {
  const EditCategoryBudgetBottomSheet({
    super.key,
    required this.categoryName,
    required this.currentTarget,
  });

  final String categoryName;
  final double currentTarget;

  @override
  State<EditCategoryBudgetBottomSheet> createState() => _EditCategoryBudgetBottomSheetState();
}

class _EditCategoryBudgetBottomSheetState extends State<EditCategoryBudgetBottomSheet> {
  late TextEditingController targetController;

  @override
  void initState() {
    super.initState();
    targetController = TextEditingController(text: widget.currentTarget.toStringAsFixed(0));
  }

  @override
  void dispose() {
    targetController.dispose();
    super.dispose();
  }

  bool _isSaving = false;

  Future<void> _saveNewBudgetLimit() async {
    final amt = double.tryParse(targetController.text) ?? 0.0;
    if (_isSaving) return;
    if (!amt.isFinite || amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid budget limit greater than zero.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await BudgetsProvider.of(context).setCategoryBudget(
        widget.categoryName,
        amt,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated "${widget.categoryName}" Budget Limit to ₹${amt.toStringAsFixed(0)}'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update budget: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emoji = Categories.categoryIcons[widget.categoryName] ?? '📌';

    return Padding(
      padding: EdgeInsets.only(
        top: 24,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Text('Edit Budget: ${widget.categoryName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: targetController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              labelText: 'Monthly Budget Limit',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveNewBudgetLimit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(Icons.check_circle_rounded),
              label: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update Budget Limit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class DepositMoneyBottomSheet extends StatefulWidget {
  const DepositMoneyBottomSheet({super.key, required this.goal});

  final SavingsGoalEntity goal;

  @override
  State<DepositMoneyBottomSheet> createState() => _DepositMoneyBottomSheetState();
}

class _DepositMoneyBottomSheetState extends State<DepositMoneyBottomSheet> {
  final depositController = TextEditingController(text: '1000');
  bool _isSaving = false;

  @override
  void dispose() {
    depositController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeposit() async {
    final amt = double.tryParse(depositController.text) ?? 0.0;
    if (_isSaving) return;
    if (!amt.isFinite || amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid deposit amount greater than zero.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await SavingsProvider.of(context).depositToGoal(widget.goal.id, amt);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deposited ₹${amt.toStringAsFixed(0)} to "${widget.goal.categoryName}"'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save deposit: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 24,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('💰 Deposit Savings: ${widget.goal.categoryName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextFormField(
            controller: depositController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              labelText: 'Deposit Amount',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<SavingsDepositEntity>>(
            future: SavingsProvider.of(context).loadDepositHistory(widget.goal.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: LinearProgressIndicator(),
                );
              }
              if (snapshot.hasError) {
                return Text(
                  'Deposit history could not be loaded.',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                );
              }
              final history = snapshot.data ?? const <SavingsDepositEntity>[];
              if (history.isEmpty) {
                return const Text(
                  'No deposits yet.',
                  style: TextStyle(fontSize: 12, color: AppColors.lightTextSecondary),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recent deposits', style: TextStyle(fontWeight: FontWeight.bold)),
                  ...history.take(3).map((deposit) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${deposit.date.day}/${deposit.date.month}/${deposit.date.year}'),
                        Text(
                          '₹${deposit.amount.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  )),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _confirmDeposit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(Icons.savings_rounded),
              label: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Add Savings Deposit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class AddSavingsGoalBottomSheet extends StatefulWidget {
  const AddSavingsGoalBottomSheet({super.key});

  @override
  State<AddSavingsGoalBottomSheet> createState() => _AddSavingsGoalBottomSheetState();
}

class _AddSavingsGoalBottomSheetState extends State<AddSavingsGoalBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final targetController = TextEditingController();
  final initialSavedController = TextEditingController(text: '0');
  bool _isSaving = false;

  @override
  void dispose() {
    titleController.dispose();
    targetController.dispose();
    initialSavedController.dispose();
    super.dispose();
  }

  Future<void> _saveGoal() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    final target = double.tryParse(targetController.text) ?? 0.0;
    final initialSaved = double.tryParse(initialSavedController.text) ?? 0.0;
    if (!initialSaved.isFinite || initialSaved < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid initial saved amount.')),
      );
      return;
    }

    final newGoal = SavingsGoalEntity(
      id: DBUtils.generateId(),
      categoryId: categoryIdForCategory(titleController.text.trim()),
      categoryName: titleController.text.trim(),
      currentAmount: initialSaved,
      targetAmount: target,
      status: initialSaved >= target
          ? SavingsGoalStatus.completed
          : SavingsGoalStatus.active,
    );

    setState(() => _isSaving = true);
    try {
      await SavingsProvider.of(context).addGoal(newGoal);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Created goal "${newGoal.categoryName}" (Target: ₹${target.toStringAsFixed(0)})'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save savings goal: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 24,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🎯 Create New Savings Goal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Goal Title',
                hintText: 'e.g. New Car, House Deposit, Bike',
                prefixIcon: Icon(Icons.flag_rounded),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Enter goal name' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: targetController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Target Amount',
                prefixText: '₹ ',
                hintText: 'e.g. 50000',
                prefixIcon: Icon(Icons.track_changes_rounded),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Enter target amount';
                final num = double.tryParse(val);
                if (num == null || num <= 0) return 'Enter valid target > 0';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: initialSavedController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Initial Saved Amount (Optional)',
                prefixText: '₹ ',
                hintText: '0',
                prefixIcon: Icon(Icons.savings_rounded),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return null;
                final amount = double.tryParse(val);
                if (amount == null || !amount.isFinite || amount < 0) {
                  return 'Enter a valid amount of 0 or more';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveGoal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save New Goal', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
