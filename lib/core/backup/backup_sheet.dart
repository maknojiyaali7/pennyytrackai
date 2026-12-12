import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_constants.dart';
import 'backup_crypto_engine.dart';
import 'backup_payload.dart';
import 'backup_service.dart';

class BackupRestoreSheet extends StatefulWidget {
  const BackupRestoreSheet({super.key});

  @override
  State<BackupRestoreSheet> createState() => _BackupRestoreSheetState();
}

class _BackupRestoreSheetState extends State<BackupRestoreSheet> {
  bool _isLoading = false;
  String _statusMessage = '';

  Future<void> _handleExport() async {
    final password = await _promptPasswordDialog(
      title: 'Encrypt Backup',
      description: 'Enter a strong password to encrypt your financial backup file. You will need this password to restore your data.',
      confirmText: 'Export Encrypted Backup',
    );

    if (password == null || password.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _statusMessage = 'Encrypting & exporting backup...';
    });

    final result = await BackupService.exportEncryptedBackup(
      password: password,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        _statusMessage = result.message;
      });

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 Encrypted backup exported! (${result.transactionCount} transactions)'),
            backgroundColor: AppColors.primary,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${result.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleRestore() async {
    try {
      final pickerResult = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (pickerResult == null || pickerResult.files.isEmpty) return;

      final selectedFile = File(pickerResult.files.single.path!);
      final fileContent = await selectedFile.readAsString();

      if (!mounted) return;

      final password = await _promptPasswordDialog(
        title: 'Decrypt & Restore Backup',
        description: 'Enter the password used when creating this encrypted backup file.',
        confirmText: 'Decrypt Backup',
      );

      if (password == null || password.trim().isEmpty) return;

      setState(() {
        _isLoading = true;
        _statusMessage = 'Decrypting & validating backup payload...';
      });

      // Decrypt and validate payload
      late BackupPayload payload;
      try {
        payload = await BackupService.validateAndDecryptBackup(
          fileContent: fileContent,
          password: password,
        );
      } on InvalidPasswordOrCorruptedBackupException catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showErrorDialog('Decryption Failed', e.message);
        }
        return;
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showErrorDialog('Decryption Error', 'Failed to decrypt backup: ${e.toString()}');
        }
        return;
      }

      if (!mounted) return;

      setState(() => _isLoading = false);

      // Show Restore Preview & Conflict Selection Dialog (Section 5, 6, 10)
      final restoreMode = await _showRestorePreviewDialog(payload);
      if (restoreMode == null) return; // User cancelled

      final bool replaceExisting = restoreMode == 'replace';

      if (replaceExisting) {
        final doubleConfirm = await _showReplaceWarningDialog();
        if (doubleConfirm != true) return;
      }

      if (!mounted) return;

      setState(() {
        _isLoading = true;
        _statusMessage = 'Restoring records atomically...';
      });

      final result = await BackupService.restoreEncryptedPayload(
        payload: payload,
        replaceExisting: replaceExisting,
        context: context,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = result.message;
        });

        if (result.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎉 Restored: ${result.transactionCount} transactions, ${result.budgetCount} budgets, ${result.goalCount} goals, ${result.debtCount} debts!'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );
          Navigator.pop(context);
        } else {
          _showErrorDialog('Restore Failed', result.message);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorDialog('Restore Failed', e.toString());
      }
    }
  }

  Future<String?> _promptPasswordDialog({
    required String title,
    required String description,
    required String confirmText,
  }) async {
    final passwordController = TextEditingController();
    bool isObscured = true;
    String? localError;

    return showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.lock_rounded, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(description, style: const TextStyle(fontSize: 12, color: AppColors.lightTextSecondary)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: passwordController,
                    obscureText: isObscured,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.key_rounded, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(isObscured ? Icons.visibility_rounded : Icons.visibility_off_rounded, size: 20),
                        onPressed: () {
                          setDialogState(() => isObscured = !isObscured);
                        },
                      ),
                    ),
                  ),
                  if (localError != null) ...[
                    const SizedBox(height: 8),
                    Text(localError!, style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final pass = passwordController.text;
                    if (pass.trim().isEmpty) {
                      setDialogState(() => localError = 'Password cannot be empty.');
                      return;
                    }
                    Navigator.pop(ctx, pass);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(confirmText),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<String?> _showRestorePreviewDialog(BackupPayload payload) async {
    String selectedMode = 'merge';

    return showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.preview_rounded, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Backup Preview & Restore'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Exported At: ${payload.exportedAt}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Contents Found in Backup:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 6),
                          Text('• ${payload.transactions.length} Transactions'),
                          Text('• ${payload.budgets.length} Category Budgets'),
                          Text('• ${payload.savingsGoals.length} Savings Goals (${payload.savingsDeposits.length} Deposits)'),
                          Text('• ${payload.debts.length} Friend Debts (${payload.debtRepayments.length} Repayments)'),
                          Text('• ${payload.receipts.length} Receipts (${payload.receiptFiles.length} Scanned Image Files)'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Select Restore Conflict Mode:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    RadioListTile<String>(
                      title: const Text('Merge & Deduplicate (Recommended)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      subtitle: const Text('Preserves current records and adds missing backup data.', style: TextStyle(fontSize: 11)),
                      value: 'merge',
                      groupValue: selectedMode,
                      onChanged: (val) => setDialogState(() => selectedMode = val!),
                    ),
                    RadioListTile<String>(
                      title: const Text('Replace All Existing Data', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.red)),
                      subtitle: const Text('Clears current app tables and replaces with backup data.', style: TextStyle(fontSize: 11)),
                      value: 'replace',
                      groupValue: selectedMode,
                      onChanged: (val) => setDialogState(() => selectedMode = val!),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, selectedMode),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedMode == 'replace' ? Colors.red : AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Confirm & Restore'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool?> _showReplaceWarningDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Warning: Replace Data'),
          ],
        ),
        content: const Text(
          'Are you sure you want to replace all current app data?\n\n'
          'Current financial transactions, budgets, savings, and debts will be replaced with the backup payload.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Replace All Data'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.security_rounded, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Encrypted Backup & Security',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                    ),
                  ),
                  const Text(
                    'AES-256-GCM Password Encrypted Backups',
                    style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Export Button
          InkWell(
            onTap: _isLoading ? null : _handleExport,
            borderRadius: BorderRadius.circular(16),
            child: Container(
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
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.lock_clock_rounded, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Export Encrypted Backup',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'AES-256-GCM password protected export with receipt files',
                          style: TextStyle(fontSize: 12, color: AppColors.lightTextSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.lightTextSecondary),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Restore Button
          InkWell(
            onTap: _isLoading ? null : _handleRestore,
            borderRadius: BorderRadius.circular(16),
            child: Container(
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
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.shield_outlined, color: Colors.green, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Restore Encrypted Backup',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Decrypt and restore financial records & receipt images',
                          style: TextStyle(fontSize: 12, color: AppColors.lightTextSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.lightTextSecondary),
                ],
              ),
            ),
          ),

          if (_isLoading) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _statusMessage,
                    style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
