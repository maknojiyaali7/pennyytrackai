import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/state/transactions_state.dart';
import '../../data/repo_base.dart';
import '../transactions/domain/entities/transaction_entity.dart';
import 'domain/entities/extracted_receipt_data.dart';
import 'domain/services/receipt_ocr_service.dart';

class ScanReceiptModalSheet extends StatefulWidget {
  final ReceiptOcrService? ocrService;
  final XFile? initialImage;

  const ScanReceiptModalSheet({
    super.key,
    this.ocrService,
    this.initialImage,
  });

  @override
  State<ScanReceiptModalSheet> createState() => _ScanReceiptModalSheetState();
}

class _ScanReceiptModalSheetState extends State<ScanReceiptModalSheet> {
  final ImagePicker _picker = ImagePicker();
  late final ReceiptOcrService _ocrService;

  XFile? _selectedImage;
  bool _isScanning = false;
  bool _isSaving = false;
  ExtractedReceiptData? _ocrResult;

  // Controllers for editable fields (Section 5)
  final TextEditingController _merchantController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = 'Groceries';
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _ocrService = widget.ocrService ?? MlKitReceiptOcrService();
    if (widget.initialImage != null) {
      _selectedImage = widget.initialImage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _processOcr();
      });
    }
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );

      if (photo != null) {
        _selectedImage = photo;
        await _processOcr();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isScanning = false;
          _validationError = 'Error selecting image: $e';
        });
      }
    }
  }

  Future<void> _processOcr() async {
    if (_selectedImage == null) return;

    setState(() {
      _isScanning = true;
      _validationError = null;
    });

    final ExtractedReceiptData result = await _ocrService.scanReceiptImage(_selectedImage!.path);

    if (mounted) {
      setState(() {
        _isScanning = false;
        _ocrResult = result;

        if (result.isReadable) {
          _merchantController.text = result.merchantName;
          _amountController.text = result.totalAmount != null ? result.totalAmount!.toStringAsFixed(2) : '';
          _selectedDate = result.receiptDate ?? DateTime.now();
          _selectedCategory = Categories.defaultCategories.contains(result.suggestedCategory)
              ? result.suggestedCategory
              : 'Groceries';
          _notesController.text = 'Scanned Receipt - ${result.merchantName}';
        } else {
          _validationError = result.errorMessage ?? 'Unreadable receipt. Please enter details manually or retry.';
        }
      });
    }
  }

  Future<void> _saveScannedTransaction() async {
    if (_isSaving) return; // Prevent duplicate submission on rapid repeated taps (Rule 19)

    final merchant = _merchantController.text.trim();
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);

    // Financial Safety Rule 12: Missing or invalid amount prevents confirmation
    if (amount == null || amount <= 0 || !amount.isFinite) {
      setState(() {
        _validationError = 'Please enter a valid positive amount greater than zero.';
      });
      return;
    }

    if (merchant.isEmpty) {
      setState(() {
        _validationError = 'Please enter a store or merchant name.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _validationError = null;
    });

    final tx = TransactionEntity(
      id: DBUtils.generateId(),
      timestamp: _selectedDate,
      amount: -amount,
      categoryName: _selectedCategory,
      categoryId: categoryIdForCategory(_selectedCategory),
      notes: _notesController.text.isNotEmpty ? _notesController.text : merchant,
      paymentMethod: 'Card',
      location: merchant,
      status: TransactionStatus.confirmed,
      receiptPath: _selectedImage?.path,
    );

    try {
      final state = TransactionsProvider.of(context);
      await state.addTransaction(tx);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎉 Receipt Saved: "${tx.name}" (₹${amount.toStringAsFixed(2)})'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _validationError = 'Database write error: $e';
        });
      }
    }
  }

  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      child: Padding(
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
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text('Scan Receipt (Real OCR)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Step 1: Source Selection (Camera / Gallery)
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
              // Scanning State
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: const Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('🔍 Running Real On-Device OCR...', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('Extracting store, total amount, and date', style: TextStyle(color: AppColors.lightTextSecondary, fontSize: 12)),
                  ],
                ),
              ),
            ] else ...[
              // Step 2 & 5: Editable Receipt Preview & Review Screen
              if (_validationError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _validationError!,
                          style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Receipt Image & Editable Form Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _ocrResult?.isReadable == true ? Icons.check_circle_rounded : Icons.warning_rounded,
                                    color: _ocrResult?.isReadable == true ? Colors.green : Colors.orange,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _ocrResult?.isReadable == true
                                        ? 'OCR Success (Confidence: ${((_ocrResult?.confidence ?? 1) * 100).toStringAsFixed(0)}%)'
                                        : 'Uncertain Receipt Details',
                                    style: TextStyle(
                                      color: _ocrResult?.isReadable == true ? Colors.green : Colors.orange,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text('Review and edit extracted details below:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Editable Merchant Name
                    TextFormField(
                      controller: _merchantController,
                      decoration: const InputDecoration(
                        labelText: 'Store / Merchant Name',
                        prefixIcon: Icon(Icons.store_rounded, size: 20),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Editable Total Amount
                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Total Amount (₹)',
                        prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 20),
                        isDense: true,
                        fillColor: (_ocrResult?.isAmountUncertain == true) ? Colors.orange.withValues(alpha: 0.1) : null,
                        filled: _ocrResult?.isAmountUncertain == true,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Editable Date Picker Field
                    InkWell(
                      onTap: () => _selectDate(context),
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Receipt Date',
                          prefixIcon: Icon(Icons.calendar_today_rounded, size: 20),
                          isDense: true,
                        ),
                        child: Text(DateFormat('dd MMM yyyy').format(_selectedDate)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Editable Category Dropdown
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_rounded, size: 20),
                        isDense: true,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCategory,
                          isDense: true,
                          items: Categories.defaultCategories.map((cat) {
                            return DropdownMenuItem<String>(
                              value: cat,
                              child: Text(cat),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedCategory = val);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'Notes / Details',
                        prefixIcon: Icon(Icons.notes_rounded, size: 20),
                        isDense: true,
                      ),
                    ),

                    // Breakdown (Subtotal, Tax, Discount) if extracted
                    if (_ocrResult != null && (_ocrResult!.subtotal != null || _ocrResult!.taxAmount != null || _ocrResult!.discountAmount != null)) ...[
                      const SizedBox(height: 12),
                      const Divider(),
                      const Text('Extracted Tax Breakdown:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(height: 4),
                      if (_ocrResult!.subtotal != null)
                        Text('Subtotal: ₹${_ocrResult!.subtotal!.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11)),
                      if (_ocrResult!.taxAmount != null)
                        Text('Tax (GST): ₹${_ocrResult!.taxAmount!.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11)),
                      if (_ocrResult!.discountAmount != null)
                        Text('Discount / Savings: ₹${_ocrResult!.discountAmount!.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, color: Colors.green)),
                    ],

                    // Expandable Raw OCR Text Section
                    if (_ocrResult != null && _ocrResult!.rawText.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ExpansionTile(
                        title: const Text('View Raw Recognized OCR Text', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        tilePadding: EdgeInsets.zero,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.black26 : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: SelectableText(
                              _ocrResult!.rawText,
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Action Buttons: Confirm & Save, Retry OCR, Cancel
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _isScanning ? null : _processOcr,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry OCR'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveScannedTransaction,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: _isSaving
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Confirm & Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
