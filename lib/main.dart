import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/backup/backup_sheet.dart';
import 'core/constants/app_constants.dart';
import 'core/state/budgets_state.dart';
import 'core/state/debts_state.dart';
import 'core/state/savings_state.dart';
import 'core/state/transactions_state.dart';
import 'features/add_transaction/add_transaction_screen.dart';
import 'features/budgets/budgets_screen.dart';
import 'features/debts/debts_screen.dart';
import 'features/home/home_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/transactions/transaction_list_screen.dart';

final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  runApp(const PennyTrackApp());
}

class PennyTrackApp extends StatefulWidget {
  const PennyTrackApp({super.key});

  @override
  State<PennyTrackApp> createState() => _PennyTrackAppState();
}

class _PennyTrackAppState extends State<PennyTrackApp> {
  late final TransactionsState _transactionsNotifier;
  late final DebtsState _debtsNotifier;
  late final SavingsState _savingsNotifier;
  late final BudgetsState _budgetsNotifier;

  @override
  void initState() {
    super.initState();
    _transactionsNotifier = TransactionsState();
    _debtsNotifier = DebtsState();
    _savingsNotifier = SavingsState();
    _budgetsNotifier = BudgetsState();
  }

  @override
  void dispose() {
    _transactionsNotifier.dispose();
    _debtsNotifier.dispose();
    _savingsNotifier.dispose();
    _budgetsNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TransactionsProvider(
      notifier: _transactionsNotifier,
      child: DebtsProvider(
        notifier: _debtsNotifier,
        child: SavingsProvider(
          notifier: _savingsNotifier,
          child: BudgetsProvider(
            notifier: _budgetsNotifier,
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: themeModeNotifier,
              builder: (context, currentMode, child) {
                return MaterialApp(
                  title: 'PennyTrack AI',
                  debugShowCheckedModeBanner: false,
                  theme: AppColors.lightTheme,
                  darkTheme: AppColors.darkTheme,
                  themeMode: currentMode,
                  home: const SplashScreen(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class PennyTrackScaffold extends StatefulWidget {
  const PennyTrackScaffold({super.key});

  @override
  State<PennyTrackScaffold> createState() => _PennyTrackScaffoldState();
}

class _PennyTrackScaffoldState extends State<PennyTrackScaffold> {
  int _currentIndex = 0;

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final screens = [
      HomeScreen(
        onNavigateToAdd: () => _switchTab(2),
        onNavigateToHistory: () => _switchTab(1),
      ),
      const TransactionListScreen(),
      AddTransactionScreen(
        onCreated: () => _switchTab(0),
      ),
      const BudgetsScreen(),
      const DebtsScreen(),
    ];

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        titleSpacing: 16,
        title: Image.asset(
          'assets/images/PennyTrack_AI_Wordmark.png',
          height: 28,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/images/PennyTrack_AI_Wallet_Icon.png',
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, Color(0xFF8B5CF6)],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'PennyTrack AI',
                style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightDividerColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_sync_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            tooltip: 'Backup & Restore Data',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => const BackupRestoreSheet(),
              );
            },
          ),
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightDividerColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 20,
              ),
            ),
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: () {
              themeModeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 68,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(
              color: isDark
                  ? AppColors.darkDividerColor.withValues(alpha: 0.5)
                  : AppColors.lightDividerColor,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.dashboard_rounded, 'Home'),
              _buildNavItem(1, Icons.receipt_long_rounded, 'History'),
              _buildNavItem(2, Icons.add_circle_rounded, 'Add', isSpecial: true),
              _buildNavItem(3, Icons.pie_chart_rounded, 'Budgets'),
              _buildNavItem(4, Icons.people_alt_rounded, 'Friends'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, {bool isSpecial = false}) {
    final isSelected = _currentIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isSpecial) {
      return InkWell(
        onTap: () => _switchTab(index),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, Color(0xFF4F46E5)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: Colors.white, size: 20),
              SizedBox(width: 4),
              Text(
                'Add',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => _switchTab(index),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected
                  ? AppColors.primary
                  : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? AppColors.primary
                    : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
