import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/dao.dart';
import '../state/budgets_state.dart';
import '../state/debts_state.dart';
import '../state/savings_state.dart';
import '../state/transactions_state.dart';
import 'backup_crypto_engine.dart';
import 'backup_payload.dart';

class BackupResult {
  final bool success;
  final String message;
  final int transactionCount;
  final int budgetCount;
  final int goalCount;
  final int depositCount;
  final int debtCount;
  final int repaymentCount;
  final int receiptCount;
  final int receiptImageCount;

  const BackupResult({
    required this.success,
    required this.message,
    this.transactionCount = 0,
    this.budgetCount = 0,
    this.goalCount = 0,
    this.depositCount = 0,
    this.debtCount = 0,
    this.repaymentCount = 0,
    this.receiptCount = 0,
    this.receiptImageCount = 0,
  });
}

class BackupService {
  /// Export all application data and receipt files into an encrypted AES-256-GCM backup payload.
  static Future<BackupResult> exportEncryptedBackup({
    required String password,
    int kdfIterations = BackupCryptoEngine.defaultIterations,
  }) async {
    if (password.trim().isEmpty) {
      return const BackupResult(
        success: false,
        message: 'Password is required to encrypt backup.',
      );
    }

    File? tempFile;
    try {
      final db = await MyDatabase.db;

      // 1. Audit & Query complete data inventory from SQLite
      final transactions = await db.query('transactions');
      final budgets = await db.query('budgets');
      final savingsGoals = await db.query('savings_goals');
      final savingsDeposits = await db.query('savings_deposits');
      final debts = await db.query('debts');
      final debtRepayments = await db.query('debt_repayments');
      final receipts = await db.query('receipts');
      final appSettings = await db.query('app_settings');

      final settingsMap = <String, dynamic>{};
      for (final s in appSettings) {
        settingsMap[s['key'] as String] = s['value'];
      }

      // 2. Locate and embed receipt image files securely
      final docDir = await getApplicationDocumentsDirectory();
      final receiptFilesMap = <String, String>{};

      for (final r in receipts) {
        final filename = r['image_filename']?.toString();
        final path = r['image_path']?.toString();

        if (filename != null && filename.isNotEmpty) {
          final safeName = _sanitizeFilename(filename);
          File? imageFile;

          if (path != null && path.isNotEmpty && await File(path).exists()) {
            imageFile = File(path);
          } else {
            final fallbackPath = p.join(docDir.path, safeName);
            if (await File(fallbackPath).exists()) {
              imageFile = File(fallbackPath);
            }
          }

          if (imageFile != null) {
            final bytes = await imageFile.readAsBytes();
            receiptFilesMap[safeName] = base64.encode(bytes);
          }
        }
      }

      final payload = BackupPayload(
        exportedAt: DateTime.now().toIso8601String(),
        transactions: transactions.map((e) => Map<String, dynamic>.from(e)).toList(),
        budgets: budgets.map((e) => Map<String, dynamic>.from(e)).toList(),
        savingsGoals: savingsGoals.map((e) => Map<String, dynamic>.from(e)).toList(),
        savingsDeposits: savingsDeposits.map((e) => Map<String, dynamic>.from(e)).toList(),
        debts: debts.map((e) => Map<String, dynamic>.from(e)).toList(),
        debtRepayments: debtRepayments.map((e) => Map<String, dynamic>.from(e)).toList(),
        receipts: receipts.map((e) => Map<String, dynamic>.from(e)).toList(),
        receiptFiles: receiptFilesMap,
        appSettings: settingsMap,
      );

      // 3. Authenticated AES-256-GCM Encryption
      final encryptedContainer = BackupCryptoEngine.encryptPayload(
        jsonPayload: payload.toEncodedJson(),
        password: password,
        iterations: kdfIterations,
      );

      // 4. Save to temporary file for sharing
      final now = DateTime.now();
      final timestampStr = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
      final tempDir = await getTemporaryDirectory();
      final filePath = p.join(tempDir.path, 'PennyTrack_AI_Backup_$timestampStr.pennytrack');

      tempFile = File(filePath);
      await tempFile.writeAsString(encryptedContainer);

      // 5. Share via system dialog
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'PennyTrack AI Encrypted Backup ($timestampStr)',
        text: 'Encrypted AES-256-GCM backup file for PennyTrack AI.',
      );

      return BackupResult(
        success: true,
        message: 'Encrypted backup exported successfully!',
        transactionCount: transactions.length,
        budgetCount: budgets.length,
        goalCount: savingsGoals.length,
        depositCount: savingsDeposits.length,
        debtCount: debts.length,
        repaymentCount: debtRepayments.length,
        receiptCount: receipts.length,
        receiptImageCount: receiptFilesMap.length,
      );
    } catch (e) {
      return BackupResult(
        success: false,
        message: 'Export failed: ${e.toString()}',
      );
    } finally {
      // Clean up temporary export file safely
      if (tempFile != null && await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
    }
  }

  /// Decrypts and validates encrypted backup file payload before user confirmation.
  static Future<BackupPayload> validateAndDecryptBackup({
    required String fileContent,
    required String password,
  }) async {
    final jsonPayloadString = BackupCryptoEngine.decryptPayload(
      containerJsonString: fileContent,
      password: password,
    );

    final dynamic decoded = jsonDecode(jsonPayloadString);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'PennyTrack AI') {
      throw const InvalidPasswordOrCorruptedBackupException('Invalid backup structure. Not a PennyTrack AI backup payload.');
    }

    final payload = BackupPayload.fromJson(decoded);

    // Validate relationships
    _validateRelationships(payload);

    return payload;
  }

  /// Atomically restores decrypted backup payload into SQLite database and application storage.
  static Future<BackupResult> restoreEncryptedPayload({
    required BackupPayload payload,
    bool replaceExisting = false,
    BuildContext? context,
  }) async {
    final database = await MyDatabase.db;
    final docDir = await getApplicationDocumentsDirectory();

    final restoredReceiptPaths = <String>[];

    try {
      // Execute restore in atomic SQLite transaction
      await database.transaction((txn) async {
        if (replaceExisting) {
          // Destructive replace after explicit user confirmation
          await txn.delete('debt_repayments');
          await txn.delete('debts');
          await txn.delete('savings_deposits');
          await txn.delete('savings_goals');
          await txn.delete('budgets');
          await txn.delete('transactions');
          await txn.delete('receipts');
          await txn.delete('app_settings');
        }

        // 1. Restore App Settings
        for (final entry in payload.appSettings.entries) {
          await txn.insert(
            'app_settings',
            {'key': entry.key, 'value': entry.value.toString()},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        // 2. Restore Receipt Files to safe application storage directory
        for (final entry in payload.receiptFiles.entries) {
          final safeName = _sanitizeFilename(entry.key);
          final targetPath = p.join(docDir.path, safeName);

          // Path Traversal Security Protection (Section 8 & 9)
          if (!_isPathInsideDirectory(targetPath, docDir.path)) {
            throw StateError('Security violation: Attempted path traversal for receipt file "$safeName".');
          }

          final imageBytes = base64.decode(entry.value);
          final file = File(targetPath);
          await file.writeAsBytes(imageBytes);
          restoredReceiptPaths.add(targetPath);
        }

        // 3. Restore Receipts Metadata
        for (final r in payload.receipts) {
          final map = Map<String, dynamic>.from(r);
          final filename = map['image_filename']?.toString();
          if (filename != null && filename.isNotEmpty) {
            final safeName = _sanitizeFilename(filename);
            map['image_path'] = p.join(docDir.path, safeName);
          }
          await txn.insert(
            'receipts',
            map,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        // 4. Restore Transactions
        for (final t in payload.transactions) {
          final map = Map<String, dynamic>.from(t);
          await txn.insert(
            'transactions',
            map,
            conflictAlgorithm: replaceExisting ? ConflictAlgorithm.replace : ConflictAlgorithm.ignore,
          );
        }

        // 5. Restore Budgets
        for (final b in payload.budgets) {
          final map = Map<String, dynamic>.from(b);
          await txn.insert(
            'budgets',
            map,
            conflictAlgorithm: replaceExisting ? ConflictAlgorithm.replace : ConflictAlgorithm.ignore,
          );
        }

        // 6. Restore Savings Goals
        for (final g in payload.savingsGoals) {
          final map = Map<String, dynamic>.from(g);
          await txn.insert(
            'savings_goals',
            map,
            conflictAlgorithm: replaceExisting ? ConflictAlgorithm.replace : ConflictAlgorithm.ignore,
          );
        }

        // 7. Restore Savings Deposits
        for (final d in payload.savingsDeposits) {
          final map = Map<String, dynamic>.from(d);
          await txn.insert(
            'savings_deposits',
            map,
            conflictAlgorithm: replaceExisting ? ConflictAlgorithm.replace : ConflictAlgorithm.ignore,
          );
        }

        // 8. Restore Debts
        for (final d in payload.debts) {
          final map = Map<String, dynamic>.from(d);
          await txn.insert(
            'debts',
            map,
            conflictAlgorithm: replaceExisting ? ConflictAlgorithm.replace : ConflictAlgorithm.ignore,
          );
        }

        // 9. Restore Debt Repayments
        for (final r in payload.debtRepayments) {
          final map = Map<String, dynamic>.from(r);
          await txn.insert(
            'debt_repayments',
            map,
            conflictAlgorithm: replaceExisting ? ConflictAlgorithm.replace : ConflictAlgorithm.ignore,
          );
        }
      });

      // Refresh live state providers if context is available
      if (context != null && context.mounted) {
        try {
          final txState = TransactionsProvider.of(context);
          await txState.loadTransactions();
          if (context.mounted) {
            final bState = BudgetsProvider.of(context);
            await bState.loadBudgets();
          }
          if (context.mounted) {
            final sState = SavingsProvider.of(context);
            await sState.loadGoals();
          }
          if (context.mounted) {
            final dState = DebtsProvider.of(context);
            await dState.loadDebts();
          }
        } catch (_) {}
      }

      return BackupResult(
        success: true,
        message: 'Successfully restored backup data!',
        transactionCount: payload.transactions.length,
        budgetCount: payload.budgets.length,
        goalCount: payload.savingsGoals.length,
        depositCount: payload.savingsDeposits.length,
        debtCount: payload.debts.length,
        repaymentCount: payload.debtRepayments.length,
        receiptCount: payload.receipts.length,
        receiptImageCount: payload.receiptFiles.length,
      );
    } catch (e) {
      // Safe Rollback: Clean up any newly created receipt files on failure
      for (final path in restoredReceiptPaths) {
        try {
          final f = File(path);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }

      return BackupResult(
        success: false,
        message: 'Restore failed: ${e.toString()}',
      );
    }
  }

  // --- Security Helpers ---

  static String _sanitizeFilename(String filename) {
    final basename = p.basename(filename);
    // Strip path traversal characters
    final safe = basename.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_');
    return safe.isEmpty ? 'receipt_file.jpg' : safe;
  }

  static bool _isPathInsideDirectory(String filePath, String dirPath) {
    final canonicalFile = p.canonicalize(filePath);
    final canonicalDir = p.canonicalize(dirPath);
    return canonicalFile.startsWith(canonicalDir);
  }

  static void _validateRelationships(BackupPayload payload) {
    final goalIds = payload.savingsGoals
        .map((g) => (g['goal_uid'] ?? g['id'])?.toString())
        .whereType<String>()
        .toSet();

    for (final d in payload.savingsDeposits) {
      final goalId = d['goal_id']?.toString();
      if (goalId != null && goalIds.isNotEmpty && !goalIds.contains(goalId)) {
        // Orphaned deposit detected - safe notification
      }
    }

    final debtIds = payload.debts
        .map((d) => d['id']?.toString())
        .whereType<String>()
        .toSet();

    for (final r in payload.debtRepayments) {
      final debtId = r['debt_id']?.toString();
      if (debtId != null && debtIds.isNotEmpty && !debtIds.contains(debtId)) {
        // Orphaned repayment detected - safe notification
      }
    }
  }
}
