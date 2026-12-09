import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/state/transactions_state.dart';
import '../../data/repo_base.dart';
import '../transactions/domain/entities/transaction_entity.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.initialTransaction,
    this.onCreated,
  });

  final TransactionEntity? initialTransaction;
  final VoidCallback? onCreated;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController amountController;
  late TextEditingController nameController;

  bool isExpense = true;
  bool _isSaving = false;
  late String selectedCategory;
  String selectedPaymentMethod = 'UPI';
  DateTime selectedDate = DateTime.now();

  final List<double> quickAmounts = [100, 250, 500, 1000, 2000, 5000];
  final List<String> paymentMethods = ['UPI', 'Cash', 'Card', 'Netbanking'];

  @override
  void initState() {
    super.initState();
    isExpense = widget.initialTransaction?.isExpense ?? true;
    selectedDate =
        widget.initialTransaction?.createdAt.toLocal() ?? DateTime.now();

    amountController = TextEditingController(
      text: widget.initialTransaction != null
          ? widget.initialTransaction!.amount.abs().toStringAsFixed(0)
          : '',
    );
    nameController = TextEditingController(
      text: widget.initialTransaction?.notes ??
          widget.initialTransaction?.name ??
          '',
    );

    final availableCategories =
        isExpense ? Categories.expenseCategories : Categories.incomeCategories;
    selectedCategory =
        widget.initialTransaction?.categoryName ?? availableCategories.first;
    selectedPaymentMethod =
        widget.initialTransaction?.paymentMethod ?? 'UPI';
  }

  @override
  void dispose() {
    amountController.dispose();
    nameController.dispose();
    super.dispose();
  }

  void _updateType(bool expense) {
    setState(() {
      isExpense = expense;
      final availableCategories =
          isExpense ? Categories.expenseCategories : Categories.incomeCategories;
      if (!availableCategories.contains(selectedCategory)) {
        selectedCategory = availableCategories.first;
      }
    });
  }

  void _selectCategory(String cat) {
    setState(() {
      selectedCategory = cat;
      if (nameController.text.trim().isEmpty) {
        nameController.text = cat;
      }
    });
  }

  void _setQuickAmount(double amount) {
    setState(() {
      amountController.text = amount.toStringAsFixed(0);
    });
  }

  Future<void> _saveTransaction() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    final parsedAmount = double.tryParse(amountController.text) ?? 0.0;
    final finalAmount = isExpense ? -parsedAmount : parsedAmount;
    final description = nameController.text.trim().isNotEmpty
        ? nameController.text.trim()
        : selectedCategory;

    final tx = TransactionEntity(
      id: widget.initialTransaction?.id ?? DBUtils.generateId(),
      timestamp: selectedDate,
      amount: finalAmount,
      categoryName: selectedCategory,
      categoryId: categoryIdForCategory(selectedCategory),
      notes: description,
      paymentMethod: selectedPaymentMethod,
      location: widget.initialTransaction?.location ?? '',
      status: widget.initialTransaction?.status ?? TransactionStatus.confirmed,
      receiptPath: widget.initialTransaction?.receiptPath,
      aiInsight: widget.initialTransaction?.aiInsight,
    );

    setState(() => _isSaving = true);

    try {
      final state = TransactionsProvider.of(context);
      if (widget.initialTransaction != null) {
        await state.updateTransaction(tx);
      } else {
        await state.addTransaction(tx);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.initialTransaction != null
                ? 'Transaction updated successfully'
                : 'Transaction saved successfully',
          ),
          backgroundColor: isExpense ? AppColors.primary : Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );

      widget.onCreated?.call();

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not save transaction. Please try again. ($error)',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableCategories =
        isExpense ? Categories.expenseCategories : Categories.incomeCategories;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEditing = widget.initialTransaction != null;

    return Scaffold(
      appBar: isEditing
          ? AppBar(title: const Text('Edit Transaction'))
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(
              left: 16.0, right: 16.0, top: 16.0, bottom: 110.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Expense'),
                      icon: Icon(Icons.arrow_upward, color: AppColors.error),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_downward, color: Colors.green),
                    ),
                  ],
                  selected: {isExpense},
                  onSelectionChanged: (set) => _updateType(set.first),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                  autofocus: widget.initialTransaction == null,
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: '₹ ',
                    hintText: '0',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter amount';
                    }
                    final num = double.tryParse(value);
                    if (num == null || num <= 0) {
                      return 'Enter valid amount > 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: quickAmounts.map((amt) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ActionChip(
                          label: Text(
                            '+₹${amt.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                          backgroundColor: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightDividerColor,
                          onPressed: _isSaving ? null : () => _setQuickAmount(amt),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Select Category',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: availableCategories.take(12).map((cat) {
                    final emoji = Categories.categoryIcons[cat] ?? '📌';
                    final isSelected = selectedCategory == cat;
                    return FilterChip(
                      selected: isSelected,
                      showCheckmark: false,
                      avatar: Text(emoji, style: const TextStyle(fontSize: 16)),
                      label: Text(cat),
                      backgroundColor:
                          isDark ? AppColors.darkSurface : Colors.white,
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
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary),
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected:
                          _isSaving ? null : (_) => _selectCategory(cat),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: selectedCategory,
                    prefixIcon: const Icon(Icons.edit_note_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Payment:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: paymentMethods.map((method) {
                            final isSelected =
                                selectedPaymentMethod == method;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6.0),
                              child: ChoiceChip(
                                label: Text(method),
                                selected: isSelected,
                                selectedColor: AppColors.primary,
                                backgroundColor:
                                    isDark ? AppColors.darkSurface : Colors.white,
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.primary
                                      : (isDark
                                          ? AppColors.darkDividerColor
                                          : AppColors.lightDividerColor),
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary),
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                onSelected: _isSaving
                                    ? null
                                    : (sel) {
                                        if (sel) {
                                          setState(() =>
                                              selectedPaymentMethod = method);
                                        }
                                      },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveTransaction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(isEditing
                            ? Icons.save_outlined
                            : Icons.flash_on_rounded),
                    label: Text(
                      _isSaving
                          ? 'Saving...'
                          : isEditing
                              ? 'Update Transaction'
                              : isExpense
                                  ? 'Save Expense'
                                  : 'Save Income',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
