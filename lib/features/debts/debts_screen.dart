import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/state/debts_state.dart';
import '../../data/repo_base.dart';
import 'domain/entities/debt_repayment_entity.dart';
import 'domain/entities/friend_debt_entity.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddDebtBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const SimpleAddDebtBottomSheet(),
    );
  }

  void _showRepaymentBottomSheet(
    BuildContext context,
    FriendDebtEntity debt,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DebtRepaymentBottomSheet(debt: debt),
    );
  }
  @override
  Widget build(BuildContext context) {
    final state = DebtsProvider.of(context);
    final allDebts = state.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.canPop(context);

    final toReceiveList = allDebts.where((d) => !d.isSettled && d.isLent).toList();
    final toPayList = allDebts.where((d) => !d.isSettled && d.isBorrowed).toList();

    final totalToReceive = state.totalLent;
    final totalToPay = state.totalBorrowed;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (state.isLoading) const LinearProgressIndicator(),
            if (state.loadError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Could not load debt records.',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: state.isLoading ? null : state.loadDebts,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            // Top Section Header & Record Action Button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (canPop)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          'Money Given & Taken',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showAddDebtBottomSheet(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                        label: const Text('Record Money', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : AppColors.lightDividerColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: AppColors.primary,
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: AppColors.primary,
                      unselectedLabelColor: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      tabs: [
                        Tab(text: 'To Receive (₹${totalToReceive.toStringAsFixed(0)})'),
                        Tab(text: 'To Pay (₹${totalToPay.toStringAsFixed(0)})'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // TabBar View Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDebtList(
                    context,
                    items: toReceiveList,
                    state: state,
                    emptyMessage: 'Nobody owes you money right now! 🎉',
                    isLentTab: true,
                    isDark: isDark,
                  ),
                  _buildDebtList(
                    context,
                    items: toPayList,
                    state: state,
                    emptyMessage: 'You don\'t owe money to anyone! 👏',
                    isLentTab: false,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDebtList(
    BuildContext context, {
    required List<FriendDebtEntity> items,
    required DebtsState state,
    required String emptyMessage,
    required bool isLentTab,
    required bool isDark,
  }) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isLentTab ? Icons.savings_outlined : Icons.check_circle_outline_rounded,
                size: 60,
                color: (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary).withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 100),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final initials = item.friendName.trim().isNotEmpty
            ? item.friendName.trim().split(' ').map((e) => e[0]).take(2).join().toUpperCase()
            : '👤';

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
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isLentTab ? Colors.green.withValues(alpha: 0.15) : AppColors.error.withValues(alpha: 0.15),
                child: Text(
                  initials,
                  style: TextStyle(
                    color: isLentTab ? Colors.green : AppColors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.friendName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.description,
                      style: TextStyle(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isLentTab
                          ? '${item.friendName} owes you ₹${item.remainingAmount.toStringAsFixed(0)}'
                          : 'You owe ${item.friendName} ₹${item.remainingAmount.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: isLentTab ? Colors.green : AppColors.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Outstanding of ₹${item.principalAmount.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showRepaymentBottomSheet(context, item),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isLentTab ? Colors.green : AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.payments_outlined, size: 16),
                label: const Text('Repay', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class SimpleAddDebtBottomSheet extends StatefulWidget {
  const SimpleAddDebtBottomSheet({super.key});

  @override
  State<SimpleAddDebtBottomSheet> createState() => _SimpleAddDebtBottomSheetState();
}

class _SimpleAddDebtBottomSheetState extends State<SimpleAddDebtBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final amountController = TextEditingController();
  final reasonController = TextEditingController();

  bool isIReceivedGave = true;

  @override
  void dispose() {
    nameController.dispose();
    amountController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  bool _isSaving = false;

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    final parsedAmount = double.tryParse(amountController.text) ?? 0.0;
    final debt = FriendDebtEntity(
      id: DBUtils.generateId(),
      friendName: nameController.text.trim(),
      amount: parsedAmount,
      description: reasonController.text.trim().isNotEmpty
          ? reasonController.text.trim()
          : 'General',
      date: DateTime.now(),
      type: isIReceivedGave ? DebtType.lent : DebtType.borrowed,
      isSettled: false,
    );

    setState(() => _isSaving = true);
    try {
      await DebtsProvider.of(context).addDebt(debt);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isIReceivedGave
                ? 'Saved: ${debt.friendName} owes you ₹${parsedAmount.toStringAsFixed(0)}'
                : 'Saved: You owe ${debt.friendName} ₹${parsedAmount.toStringAsFixed(0)}',
          ),
          backgroundColor: isIReceivedGave ? Colors.green : AppColors.error,
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save debt: $error'),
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
            const Text('🤝 Money Given / Taken', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            // Simple 2-Option Selector
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment<bool>(
                  value: true,
                  label: Text('🟢 I Gave Money'),
                ),
                ButtonSegment<bool>(
                  value: false,
                  label: Text('🔴 I Took Money'),
                ),
              ],
              selected: {isIReceivedGave},
              onSelectionChanged: (set) => setState(() => isIReceivedGave = set.first),
            ),
            const SizedBox(height: 16),

            // Friend Name
            TextFormField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Friend Name',
                hintText: 'e.g. Rahul, Amit, Priya',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Enter friend name' : null,
            ),
            const SizedBox(height: 14),

            // Amount
            TextFormField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '₹ ',
                hintText: '0',
                prefixIcon: Icon(Icons.attach_money_rounded),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Enter amount';
                final num = double.tryParse(val);
                if (num == null || num <= 0) return 'Enter valid amount > 0';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Reason / Notes
            TextFormField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'What for? (Optional)',
                hintText: 'e.g. Dinner, Concert ticket',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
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
                    : const Text('Save Record', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DebtRepaymentBottomSheet extends StatefulWidget {
  const DebtRepaymentBottomSheet({super.key, required this.debt});

  final FriendDebtEntity debt;

  @override
  State<DebtRepaymentBottomSheet> createState() =>
      _DebtRepaymentBottomSheetState();
}

class _DebtRepaymentBottomSheetState extends State<DebtRepaymentBottomSheet> {
  late final TextEditingController amountController;
  final noteController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    amountController = TextEditingController(
      text: widget.debt.remainingAmount.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _saveRepayment() async {
    final amount = double.tryParse(amountController.text) ?? 0;
    if (_isSaving) return;
    if (!amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid repayment amount greater than zero.')),
      );
      return;
    }
    if (amount > widget.debt.remainingAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Maximum repayment is ₹${widget.debt.remainingAmount.toStringAsFixed(2)}.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await DebtsProvider.of(context).recordRepayment(
        widget.debt.id,
        amount,
        note: noteController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            amount >= widget.debt.remainingAmount
                ? 'Debt settled with ${widget.debt.friendName}.'
                : 'Repayment of ₹${amount.toStringAsFixed(0)} saved.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save repayment: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyFuture =
        DebtsProvider.of(context).loadRepaymentHistory(widget.debt.id);

    return Padding(
      padding: EdgeInsets.only(
        top: 24,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Repayment with ${widget.debt.friendName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Outstanding: ₹${widget.debt.remainingAmount.toStringAsFixed(2)}',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Repayment Amount',
                prefixText: '₹ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Note (Optional)',
                hintText: 'e.g. First installment',
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Repayment history',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            FutureBuilder<List<DebtRepaymentEntity>>(
              future: historyFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return Text(
                    'Could not load repayment history.',
                    style: TextStyle(color: AppColors.error),
                  );
                }
                final history =
                    snapshot.data ?? const <DebtRepaymentEntity>[];
                if (history.isEmpty) {
                  return const Text(
                    'No repayments recorded yet.',
                    style: TextStyle(fontSize: 12),
                  );
                }
                return Column(
                  children: history.take(5).map((repayment) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${repayment.date.day}/${repayment.date.month}/${repayment.date.year}  ${repayment.note}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(
                            '₹${repayment.amount.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveRepayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Save Repayment',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
