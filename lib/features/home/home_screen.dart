import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/state/debts_state.dart';
import '../../core/state/transactions_state.dart';
import '../add_transaction/add_transaction_screen.dart';
import '../ai_assistant/ai_assistant_sheet.dart';
import '../debts/debts_screen.dart';
import '../receipts/receipt_scanner_sheet.dart';
import '../transactions/domain/entities/transaction_entity.dart';
import '../transactions/transaction_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onNavigateToAdd, this.onNavigateToHistory});

  final VoidCallback? onNavigateToAdd;
  final VoidCallback? onNavigateToHistory;

  void _showAiAssistantSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AiAssistantSheet(),
    );
  }

  void _openReceiptScanner(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ScanReceiptModalSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = TransactionsProvider.of(context);
    final transactionsList = state.value;

    final balance = state.totalBalance;
    final income = state.totalIncome;
    final expense = state.totalExpense;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => state.loadTransactions(),
        child: ListView(
          padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 100.0),
          children: [
            // User Personalized Header
            _buildPersonalizedHeader(context, isDark),
            const SizedBox(height: 16),

            // Glassmorphic Hero Balance Card
            _buildBalanceHeroCard(context, balance: balance, income: income, expense: expense),
            const SizedBox(height: 16),

            // Income & Expense Summary Cards
            Row(
              children: [
                Expanded(
                  child: _buildSummaryBadge(
                    context,
                    title: 'Total Income',
                    amount: income,
                    color: const Color(0xFF10B981),
                    icon: Icons.south_west_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSummaryBadge(
                    context,
                    title: 'Total Spent',
                    amount: expense,
                    color: AppColors.error,
                    icon: Icons.north_east_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Monthly Category Spending Visualizer Bar
            _buildSpendingDistributionVisualizer(context, transactionsList, isDark),
            const SizedBox(height: 20),

            // Friends Debt Quick Overview Banner
            _buildFriendsDebtBanner(context),
            const SizedBox(height: 20),

            // Quick Actions Bar
            _buildQuickActionsRow(context),
            const SizedBox(height: 24),

            // Recent Transactions Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Transactions',
                  style: AppColors.getBoldTextStyle(
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                TextButton(
                  onPressed: onNavigateToHistory ??
                      () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const TransactionListScreen()),
                          ),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Transactions List
            if (transactionsList.isEmpty)
              _buildEmptyState()
            else
              ...transactionsList.take(6).map((tx) => _buildRichTransactionTile(context, tx, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalizedHeader(BuildContext context, bool isDark) {
    final now = DateTime.now();
    final currentMonthYear = DateFormat('MMM yyyy').format(now);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primary,
              child: Text('👋', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome Back,',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                Text(
                  'Financial Dashboard',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: () => _showAiAssistantSheet(context),
              tooltip: 'Open AI Assistant',
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightDividerColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 12, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(currentMonthYear, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBalanceHeroCard(
    BuildContext context, {
    required double balance,
    required double income,
    required double expense,
  }) {
    // Dynamic savings rate calculation
    final savingsPct = income > 0 ? (((income - expense) / income) * 100).clamp(-100.0, 100.0) : 0.0;
    final isPositive = savingsPct >= 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF4F46E5), Color(0xFF3730A3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Net Balance',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              if (income > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        color: isPositive ? Colors.greenAccent : AppColors.expenseRed,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${isPositive ? '+' : ''}${savingsPct.toStringAsFixed(1)}% Saved',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₹${balance.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: () => _showAiAssistantSheet(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white38),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome_rounded, color: Colors.amberAccent, size: 16),
                  SizedBox(width: 6),
                  Text(
                    '✨ Ask AI Assistant to log expenses',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, color: Colors.white70, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBadge(
    BuildContext context, {
    required String title,
    required double amount,
    required Color color,
    required IconData icon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: color.withValues(alpha: 0.2),
                child: Icon(icon, color: color, size: 14),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpendingDistributionVisualizer(BuildContext context, List<TransactionEntity> transactions, bool isDark) {
    final categoryTotals = <String, double>{};
    double totalSpent = 0;

    for (final tx in transactions) {
      if (tx.isExpense) {
        final amt = tx.amount.abs();
        categoryTotals[tx.categoryName] = (categoryTotals[tx.categoryName] ?? 0) + amt;
        totalSpent += amt;
      }
    }

    if (totalSpent == 0) return const SizedBox.shrink();

    final palette = [
      Colors.indigo,
      Colors.teal,
      Colors.amber,
      Colors.pink,
      Colors.purple,
      Colors.cyan,
    ];

    int colorIdx = 0;
    final categorySegments = categoryTotals.entries.take(5).map((e) {
      final color = palette[colorIdx % palette.length];
      colorIdx++;
      final pct = (e.value / totalSpent) * 100;
      final icon = Categories.categoryIcons[e.key] ?? '📌';
      return {
        'name': e.key,
        'pct': pct,
        'color': color,
        'icon': icon,
      };
    }).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkDividerColor : AppColors.lightDividerColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Spending Distribution',
                style: AppColors.getBoldTextStyle(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              const Icon(Icons.donut_small_rounded, size: 18, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 12),

          // Multi-color Segmented Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: Row(
                children: categorySegments.map((seg) {
                  final pct = seg['pct'] as double;
                  final color = seg['color'] as Color;
                  return Expanded(
                    flex: pct.round().clamp(1, 100),
                    child: Container(color: color),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Category Chips Row
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: categorySegments.map((seg) {
              final name = seg['name'] as String;
              final pct = seg['pct'] as double;
              final color = seg['color'] as Color;
              final icon = seg['icon'] as String;

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  Text('$icon $name ', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                  Text('${pct.toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsDebtBanner(BuildContext context) {
    try {
      final debtsState = DebtsProvider.of(context);
      final totalLent = debtsState.totalLent;
      final totalBorrowed = debtsState.totalBorrowed;

      return InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DebtsScreen()),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Colors.blue,
                child: Icon(Icons.handshake_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Money Given & Taken', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text(
                      'To Receive: ₹${totalLent.toStringAsFixed(0)} • To Pay: ₹${totalBorrowed.toStringAsFixed(0)}',
                      style: const TextStyle(color: AppColors.lightTextSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.lightTextSecondary),
            ],
          ),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  Widget _buildQuickActionsRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildActionButton(
          context,
          icon: Icons.add_circle_outline_rounded,
          label: 'Add Expense',
          color: AppColors.primary,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
          ),
        ),
        _buildActionButton(
          context,
          icon: Icons.people_alt_outlined,
          label: 'Friends',
          color: Colors.blue,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DebtsScreen()),
          ),
        ),
        _buildActionButton(
          context,
          icon: Icons.qr_code_scanner_rounded,
          label: 'Scan Receipt',
          color: Colors.teal,
          onTap: () => _openReceiptScanner(context),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildRichTransactionTile(BuildContext context, TransactionEntity tx, TransactionsState state) {
    final emoji = tx.categoryIcon;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkDividerColor : AppColors.lightDividerColor,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tx.isIncome ? Colors.green.withValues(alpha: 0.15) : (isDark ? AppColors.darkSurface : const Color(0xFFF1F5F9)),
            shape: BoxShape.circle,
          ),
          child: Text(emoji, style: const TextStyle(fontSize: 22)),
        ),
        title: Text(
          tx.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          ),
        ),
        subtitle: Row(
          children: [
            Text(
              tx.categoryName,
              style: TextStyle(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                tx.paymentMethod,
                style: TextStyle(
                  fontSize: 10,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
            ),
          ],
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
                const SizedBox(height: 2),
                Text(
                  formatDate(tx.createdAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert,
                size: 18,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
              onSelected: (action) {
                if (action == 'delete') {
                  state.deleteTransaction(tx.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Deleted "${tx.name}"')),
                  );
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: AppColors.error)),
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

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: const Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.lightTextSecondary),
          SizedBox(height: 12),
          Text(
            'No transactions yet\nTap "+ Add Transaction" or ask AI Assistant!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.lightTextSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

String formatDate(DateTime date) {
  final now = DateTime.now();
  final difference = now.difference(date);
  if (difference.inDays == 0) {
    if (difference.inMinutes < 60) {
      return 'Just now';
    }
    return '${difference.inHours} hrs ago';
  } else if (difference.inDays == 1) {
    return 'Yesterday';
  } else if (difference.inDays < 7) {
    return '${difference.inDays} days ago';
  }

  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
