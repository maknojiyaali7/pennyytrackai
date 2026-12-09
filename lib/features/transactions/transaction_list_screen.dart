import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/state/transactions_state.dart';
import '../add_transaction/add_transaction_screen.dart';
import 'domain/entities/transaction_entity.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key, this.initialId});

  final String? initialId;

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final state = TransactionsProvider.of(context);
    final allTransactions = state.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.canPop(context);

    final filtered = allTransactions.where((tx) {
      final matchesQuery = _searchQuery.isEmpty ||
          tx.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          tx.categoryName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          tx.notes.toLowerCase().contains(_searchQuery.toLowerCase());

      bool matchesCategory = true;
      if (_selectedCategory == 'Income') {
        matchesCategory = tx.isIncome;
      } else if (_selectedCategory == 'Expenses') {
        matchesCategory = tx.isExpense;
      } else if (_selectedCategory != 'All') {
        matchesCategory = tx.categoryName == _selectedCategory;
      }

      return matchesQuery && matchesCategory;
    }).toList();

    final totalFilteredAmount =
        filtered.fold<double>(0.0, (sum, tx) => sum + tx.amount);

    return Scaffold(
      appBar: canPop
          ? AppBar(
              title: const Text('Transaction History'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            )
          : null,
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
                        'Could not load transactions.',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: state.isLoading ? null : state.loadTransactions,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search transactions...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () =>
                                  setState(() => _searchQuery = ''),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All', isDark),
                        _buildFilterChip('Income', isDark),
                        _buildFilterChip('Expenses', isDark),
                        ...Categories.expenseCategories
                            .take(6)
                            .map((cat) => _buildFilterChip(cat, isDark)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: isDark
                  ? AppColors.darkSurface
                  : AppColors.lightDividerColor,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${filtered.length} Transactions',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Net: ₹${totalFilteredAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: totalFilteredAmount >= 0
                          ? Colors.green
                          : AppColors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.isLoading && filtered.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'No matching transactions found.',
                            style: TextStyle(color: AppColors.lightTextSecondary),
                          ),
                        )
                      : ListView.builder(
                      padding: const EdgeInsets.only(
                        left: 16,
                        right: 16,
                        top: 16,
                        bottom: 110,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final tx = filtered[index];
                        return _buildTransactionCard(
                            context, tx, state, isDark);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isDark) {
    final isSelected = _selectedCategory == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        selectedColor: AppColors.primary,
        side: BorderSide(
          color: isSelected
              ? AppColors.primary
              : (isDark
                  ? AppColors.darkDividerColor
                  : AppColors.lightDividerColor),
        ),
        labelStyle: TextStyle(
          color: isSelected
              ? Colors.white
              : (isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        onSelected: (selected) {
          if (selected) {
            setState(() => _selectedCategory = label);
          }
        },
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    TransactionEntity tx,
    TransactionsState state,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color:
            isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark ? AppColors.darkDividerColor : AppColors.lightDividerColor,
        ),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: tx.isIncome
              ? Colors.green.withValues(alpha: 0.15)
              : (isDark
                  ? AppColors.darkSurface
                  : const Color(0xFFF1F5F9)),
          child: Text(tx.categoryIcon, style: const TextStyle(fontSize: 20)),
        ),
        title: Text(
          tx.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color:
                isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          ),
        ),
        subtitle: Text(
          '${tx.categoryName} • ${tx.paymentMethod}',
          style: TextStyle(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
            fontSize: 12,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${tx.isIncome ? '+' : '-'}₹${tx.amount.abs().toStringAsFixed(2)}',
                  style: TextStyle(
                    color: tx.isIncome ? Colors.green : AppColors.error,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '${tx.createdAt.day}/${tx.createdAt.month}/${tx.createdAt.year}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert,
                size: 18,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
              onSelected: (action) async {
                if (action == 'edit') {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AddTransactionScreen(
                        initialTransaction: tx,
                      ),
                    ),
                  );
                } else if (action == 'delete') {
                  try {
                    await state.deleteTransaction(tx.id);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Deleted "${tx.name}"')),
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not delete transaction: $error'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline,
                          color: AppColors.error, size: 18),
                      SizedBox(width: 8),
                      Text('Delete',
                          style: TextStyle(color: AppColors.error)),
                    ],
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
