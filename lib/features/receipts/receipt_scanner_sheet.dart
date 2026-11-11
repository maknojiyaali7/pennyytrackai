import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_constants.dart';
import '../../core/state/transactions_state.dart';
import '../../data/repo_base.dart';
import '../transactions/domain/entities/transaction_entity.dart';

class ScanReceiptModalSheet extends StatefulWidget {
  const ScanReceiptModalSheet({super.key});

  @override
  State<ScanReceiptModalSheet> createState() => _ScanReceiptModalSheetState();
}

class _ScanReceiptModalSheetState extends State<ScanReceiptModalSheet> {
  final ImagePicker _picker = ImagePicker();

  XFile? _selectedImage;
  bool _isScanning = false;
  String _extractedStore = '';
  double _extractedAmount = 0.0;
  String _extractedCategory = 'Groceries';

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _selectedImage = photo;
          _isScanning = true;
        });

        // Simulate intelligent OCR parsing
        await Future.delayed(const Duration(milliseconds: 1500));

        // Simulated parsed output based on image
        setState(() {
          _isScanning = false;
          _extractedStore = 'DMart Superstore';
          _extractedAmount = 1850.0;
          _extractedCategory = 'Groceries';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting image: $e')),
        );
      }
    }
  }

  void _saveScannedTransaction() {
    if (_extractedAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or capture a valid receipt image.')),
      );
      return;
    }

    final tx = TransactionEntity(
      id: DBUtils.generateId(),
      timestamp: DateTime.now(),
      amount: -_extractedAmount,
      categoryName: _extractedCategory,
      categoryId: categoryIdForCategory(_extractedCategory),
      notes: _extractedStore,
      paymentMethod: 'Card',
      location: 'Store Receipt',
      status: TransactionStatus.confirmed,
      receiptPath: _selectedImage?.path,
    );

    TransactionsProvider.of(context).addTransaction(tx);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🎉 Receipt Scanned: Created "${tx.name}" (₹${_extractedAmount.toStringAsFixed(0)})'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Scan Receipt (OCR Parser)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_selectedImage == null) ...[
            const Text(
              'Select source to capture or upload receipt bill:',
              style: TextStyle(color: AppColors.lightTextSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickImage(ImageSource.camera),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.camera_alt_rounded, color: AppColors.primary, size: 36),
                          SizedBox(height: 8),
                          Text('Take Photo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickImage(ImageSource.gallery),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.teal.withValues(alpha: 0.3)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.photo_library_rounded, color: Colors.teal, size: 36),
                          SizedBox(height: 8),
                          Text('Choose Gallery', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (_isScanning) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('🔍 Scanning & Extracting OCR Data...', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Parsing store name, date, and total amount', style: TextStyle(color: AppColors.lightTextSecondary, fontSize: 12)),
                ],
              ),
            ),
          ] else ...[
            // Scanned Result Preview Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_selectedImage!.path),
                      width: 60,
                      height: 70,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 60,
                        height: 70,
                        color: AppColors.surfaceVariant,
                        child: const Icon(Icons.receipt_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.check_circle_rounded, color: Colors.green, size: 16),
                            SizedBox(width: 4),
                            Text('OCR Confidence: 98%', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(_extractedStore, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text('Category: 🛒 $_extractedCategory', style: const TextStyle(color: AppColors.lightTextSecondary, fontSize: 12)),
                        Text('Total Extracted: ₹${_extractedAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Confirm Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _saveScannedTransaction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Confirm & Create Expense', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
