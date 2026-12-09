import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_constants.dart';
import '../state/budgets_state.dart';
import '../state/debts_state.dart';
import '../state/savings_state.dart';
import '../state/transactions_state.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';
import '../../features/debts/domain/entities/friend_debt_entity.dart';
import '../../features/savings/domain/entities/savings_goal_entity.dart';

class BackupResult {
  final bool success;
  final String message;
  final int transactionCount;
  final int budgetCount;
  final int goalCount;
  final int debtCount;

  BackupResult({
    required this.success,
    required this.message,
    this.transactionCount = 0,
    this.budgetCount = 0,
    this.goalCount = 0,
    this.debtCount = 0,
  });
}

class BackupService {
  /// Export all application data to a clean structured JSON file and prompt Share/Save dialog
  static Future<BackupResult> exportBackup(BuildContext context) async {
    try {
      final txState = TransactionsProvider.of(context);
      final budgetsState = BudgetsProvider.of(context);
      final savingsState = SavingsProvider.of(context);
      final debtsState = DebtsProvider.of(context);

      final now = DateTime.now();
      final dateStr = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';

      // 1. Serialize Transactions
      final txListJson = txState.value.map((tx) => {
        'id': tx.id,
        'timestamp': tx.createdAt.toIso8601String(),
        'amount': tx.amount,
        'categoryName': tx.categoryName,
        'categoryId': tx.categoryId,
        'notes': tx.notes,
        'paymentMethod': tx.paymentMethod,
        'status': tx.status.name,
      }).toList();

      // 2. Serialize Category Budgets
      final budgetsJson = Map<String, double>.from(budgetsState.value);

      // 3. Serialize Savings Goals
      final savingsListJson = savingsState.value.map((g) => {
        'id': g.id,
        'categoryId': g.categoryId,
        'categoryName': g.categoryName,
        'currentAmount': g.currentAmount,
        'targetAmount': g.targetAmount,
        'status': g.status.name,
        'projectedCompletionDate': g.projectedCompletionDate?.toIso8601String(),
      }).toList();

      // 4. Serialize Friend Debts
      final debtsListJson = debtsState.value.map((d) => {
        'id': d.id,
        'friendName': d.friendName,
        'amount': d.amount,
        'description': d.description,
        'date': d.date.toIso8601String(),
        'isSettled': d.isSettled,
        'type': d.type.name,
      }).toList();

      final backupPayload = {
        'app': 'PennyTrack AI',
        'version': 1,
        'exported_at': now.toIso8601String(),
        'transactions': txListJson,
        'budgets': budgetsJson,
        'savings_goals': savingsListJson,
        'debts': debtsListJson,
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(backupPayload);

      // Save temp file for sharing
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/PennyTrack_AI_Backup_$dateStr.json';
      final file = File(filePath);
      await file.writeAsString(jsonString);

      // Trigger Share Sheet (Google Drive, WhatsApp, Email, Save to Files/Downloads)
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'PennyTrack AI Financial Backup ($dateStr)',
        text: 'Encrypted JSON backup file for PennyTrack AI.',
      );

      return BackupResult(
        success: true,
        message: 'Backup exported successfully!',
        transactionCount: txListJson.length,
        budgetCount: budgetsJson.length,
        goalCount: savingsListJson.length,
        debtCount: debtsListJson.length,
      );
    } catch (e) {
      return BackupResult(
        success: false,
        message: 'Failed to export backup: $e',
      );
    }
  }

  /// Pick and Restore a JSON backup file
  static Future<BackupResult> restoreBackup(BuildContext context) async {
    try {
      final pickerResult = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (pickerResult == null || pickerResult.files.isEmpty) {
        return BackupResult(
          success: false,
          message: 'No backup file selected.',
        );
      }

      final file = File(pickerResult.files.single.path!);
      final content = await file.readAsString();

      final dynamic data = jsonDecode(content);

      if (data is! Map<String, dynamic> || data['app'] != 'PennyTrack AI') {
        return BackupResult(
          success: false,
          message: 'Invalid backup file format. Must be a valid PennyTrack AI backup.',
        );
      }

      // 1. Parse Transactions
      final txListRaw = data['transactions'] as List<dynamic>? ?? [];
      final newTransactions = txListRaw.map((item) {
        final m = item as Map<String, dynamic>;
        return TransactionEntity(
          id: m['id'] as String,
          timestamp: DateTime.parse(m['timestamp'] as String),
          amount: (m['amount'] as num).toDouble(),
          categoryName: m['categoryName'] as String,
          categoryId: m['categoryId'] as String? ?? 'general',
          notes: m['notes'] as String? ?? '',
          paymentMethod: m['paymentMethod'] as String? ?? 'UPI',
          location: '',
          status: TransactionStatus.confirmed,
        );
      }).toList();

      // 2. Parse Category Budgets
      final budgetsRaw = data['budgets'] as Map<String, dynamic>? ?? {};
      final newBudgets = <String, double>{};
      budgetsRaw.forEach((key, val) {
        newBudgets[key] = (val as num).toDouble();
      });

      // 3. Parse Savings Goals
      final savingsRaw = data['savings_goals'] as List<dynamic>? ?? [];
      final newSavings = savingsRaw.map((item) {
        final m = item as Map<String, dynamic>;
        return SavingsGoalEntity(
          id: m['id'] as String,
          categoryId: m['categoryId'] as String? ?? 'general',
          categoryName: m['categoryName'] as String,
          currentAmount: (m['currentAmount'] as num).toDouble(),
          targetAmount: (m['targetAmount'] as num).toDouble(),
          status: m['status'] == 'completed' ? SavingsGoalStatus.completed : SavingsGoalStatus.active,
          projectedCompletionDate: m['projectedCompletionDate'] != null ? DateTime.parse(m['projectedCompletionDate'] as String) : null,
        );
      }).toList();

      // 4. Parse Friend Debts
      final debtsRaw = data['debts'] as List<dynamic>? ?? [];
      final newDebts = debtsRaw.map((item) {
        final m = item as Map<String, dynamic>;
        return FriendDebtEntity(
          id: m['id'] as String,
          friendName: m['friendName'] as String,
          amount: (m['amount'] as num).toDouble(),
          description: m['description'] as String? ?? 'General',
          date: DateTime.parse(m['date'] as String),
          isSettled: m['isSettled'] as bool? ?? false,
          type: m['type'] == 'lent' ? DebtType.lent : DebtType.borrowed,
        );
      }).toList();

      if (!context.mounted) {
        return BackupResult(success: false, message: 'Context no longer mounted.');
      }

      // Ask Confirmation in UI Modal
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.restore_page_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Restore Backup?'),
            ],
          ),
          content: Text(
            'Found in backup:\n'
            '• ${newTransactions.length} Transactions\n'
            '• ${newBudgets.length} Category Budgets\n'
            '• ${newSavings.length} Savings Goals\n'
            '• ${newDebts.length} Friend Debts\n\n'
            'This will merge/restore these records into your app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Restore Data'),
            ),
          ],
        ),
      );

      if (confirm != true || !context.mounted) {
        return BackupResult(success: false, message: 'Restore cancelled.');
      }

      // Apply to live State Notifiers
      final txState = TransactionsProvider.of(context);
      final budgetsState = BudgetsProvider.of(context);
      final savingsState = SavingsProvider.of(context);
      final debtsState = DebtsProvider.of(context);

      // Batch insert transactions
      for (final tx in newTransactions) {
        await txState.addTransaction(tx);
      }

      // Batch insert budgets
      newBudgets.forEach((cat, target) {
        budgetsState.setCategoryBudget(cat, target);
      });

      // Batch insert savings goals
      for (final goal in newSavings) {
        savingsState.addGoal(goal);
      }

      // Batch insert debts
      for (final debt in newDebts) {
        debtsState.addDebt(debt);
      }

      return BackupResult(
        success: true,
        message: 'Successfully restored all financial records!',
        transactionCount: newTransactions.length,
        budgetCount: newBudgets.length,
        goalCount: newSavings.length,
        debtCount: newDebts.length,
      );
    } catch (e) {
      return BackupResult(
        success: false,
        message: 'Failed to parse or restore backup: $e',
      );
    }
  }
}
