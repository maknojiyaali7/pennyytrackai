import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/ai/ai_transaction_parser.dart';
import '../../core/ai/parsed_transaction_intent.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/category_constants.dart';
import '../../core/state/transactions_state.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';

class AiChatMessage {
  final String id;
  final String sender; // 'user' or 'ai'
  final String text;
  final ParsedTransactionIntent? parsedIntent;
  TransactionEntity? pendingTransaction;
  bool isConfirmed;
  bool isCancelled;
  bool isEditing;
  String? saveError;

  AiChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    this.parsedIntent,
    this.pendingTransaction,
    this.isConfirmed = false,
    this.isCancelled = false,
    this.isEditing = false,
    this.saveError,
  });
}

class AiAssistantSheet extends StatefulWidget {
  const AiAssistantSheet({super.key});

  @override
  State<AiAssistantSheet> createState() => _AiAssistantSheetState();
}

class _AiAssistantSheetState extends State<AiAssistantSheet> {
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ParsedTransactionIntent? _activeContext;
  bool _isProcessingSave = false;

  final List<AiChatMessage> _messages = [
    AiChatMessage(
      id: 'msg-welcome',
      sender: 'ai',
      text: '👋 Hi! I am PennyTrack AI Assistant.\n\n• Type an expense or income: "I spent 250 on lunch today"\n• Or ask questions: "What is my balance?" or "How much did I spend?"',
    ),
  ];

  final List<String> _quickPrompts = [
    'I spent 250 on lunch today 🍕',
    'Received 15000 salary 💰',
    'Paid 500 for petrol yesterday ⛽',
    'What is my balance? 📊',
  ];

  void _sendMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _chatController.clear();

    setState(() {
      _messages.add(
        AiChatMessage(
          id: 'user-${DateTime.now().microsecondsSinceEpoch}',
          sender: 'user',
          text: trimmed,
        ),
      );
    });

    _scrollToBottom();

    final state = TransactionsProvider.of(context);

    // Parse Natural Language Input with optional context from previous turn
    final result = AiTransactionParser.parseNaturalLanguage(
      trimmed,
      totalBalance: state.totalBalance,
      totalSpent: state.totalExpense,
      totalIncome: state.totalIncome,
      transactions: state.value,
      previousContext: _activeContext,
    );

    // Update active context for multi-turn clarification
    if (result.needsClarification) {
      _activeContext = result;
    } else {
      _activeContext = null;
    }

    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) {
        setState(() {
          _messages.add(
            AiChatMessage(
              id: 'ai-${DateTime.now().microsecondsSinceEpoch}',
              sender: 'ai',
              text: result.aiResponseText,
              parsedIntent: result,
              pendingTransaction: result.pendingTransaction,
            ),
          );
        });
        _scrollToBottom();
      }
    });
  }

  Future<void> _confirmAndSaveTransaction(AiChatMessage msg) async {
    // Prevent duplicate saves on rapid repeated taps or already confirmed/cancelled transactions
    if (_isProcessingSave || msg.isConfirmed || msg.isCancelled || msg.pendingTransaction == null) {
      return;
    }

    setState(() {
      _isProcessingSave = true;
      msg.saveError = null;
    });

    final txToSave = msg.pendingTransaction!;

    // Financial Safety Rule 8: Validate amount > 0 and finite
    if (!txToSave.amount.isFinite || txToSave.amount.abs() <= 0) {
      setState(() {
        _isProcessingSave = false;
        msg.saveError = 'Invalid amount. Amount must be greater than zero.';
      });
      return;
    }

    try {
      final state = TransactionsProvider.of(context);
      // Persist transaction to repository and state
      await state.addTransaction(txToSave);

      if (mounted) {
        setState(() {
          msg.isConfirmed = true;
          msg.isEditing = false;
          _isProcessingSave = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isProcessingSave = false;
          msg.saveError = 'Database write failed: ${error.toString()}';
        });
      }
    }
  }

  void _cancelProposedTransaction(AiChatMessage msg) {
    if (msg.isConfirmed || msg.isCancelled) return;
    setState(() {
      msg.isCancelled = true;
      msg.isEditing = false;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF8B5CF6)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PennyTrack AI Assistant',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                      const Text(
                        'Smart transaction parser with user confirmation',
                        style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Quick Suggestion Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: _quickPrompts.map((prompt) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ActionChip(
                    label: Text(prompt, style: const TextStyle(fontSize: 12)),
                    backgroundColor: isDark
                        ? AppColors.darkCardBackground
                        : AppColors.primaryContainer.withValues(alpha: 0.3),
                    labelStyle: TextStyle(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                    ),
                    onPressed: () => _sendMessage(prompt),
                  ),
                );
              }).toList(),
            ),
          ),

          // Chat Messages List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg.sender == 'user';

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppColors.primary
                          : (isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isUser ? 18 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 18),
                      ),
                      border: isUser
                          ? null
                          : Border.all(
                              color: isDark ? AppColors.darkDividerColor : AppColors.lightDividerColor,
                            ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.text,
                          style: TextStyle(
                            color: isUser
                                ? Colors.white
                                : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),

                        // Transaction Preview Card Widget (Rule 6: Mandatory Confirmation Preview)
                        if (msg.pendingTransaction != null) ...[
                          const SizedBox(height: 12),
                          _buildPreviewCard(context, msg, isDark),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom Input Bar
          SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 8,
                bottom: MediaQuery.of(context).viewInsets.bottom + 12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatController,
                      onSubmitted: _sendMessage,
                      decoration: InputDecoration(
                        hintText: 'Type "I spent 250 on lunch today"...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: isDark ? AppColors.darkCardBackground : AppColors.lightCardBackground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _sendMessage(_chatController.text),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(12),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(BuildContext context, AiChatMessage msg, bool isDark) {
    final tx = msg.pendingTransaction!;

    if (msg.isConfirmed) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Text(tx.categoryIcon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saved ${tx.isIncome ? "Income" : "Expense"}: ₹${tx.amount.abs().toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.green),
                  ),
                  Text(
                    '${tx.categoryName} • ${tx.paymentMethod}',
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87),
                  ),
                ],
              ),
            ),
            const Icon(Icons.check_circle_rounded, color: Colors.green, size: 20),
          ],
        ),
      );
    }

    if (msg.isCancelled) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
            SizedBox(width: 8),
            Text(
              'Transaction Cancelled (Nothing Saved)',
              style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (tx.isIncome ? Colors.green : Colors.red).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tx.isIncome ? '🟢 PROPOSED INCOME' : '🔴 PROPOSED EXPENSE',
                  style: TextStyle(
                    color: tx.isIncome ? Colors.green : Colors.red,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  msg.isEditing ? Icons.check_rounded : Icons.edit_note_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                tooltip: msg.isEditing ? 'Done Editing' : 'Edit Details',
                onPressed: () {
                  setState(() => msg.isEditing = !msg.isEditing);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (msg.isEditing)
            _buildInlineEditor(msg, tx)
          else ...[
            Row(
              children: [
                Text(tx.categoryIcon, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '₹${tx.amount.abs().toStringAsFixed(2)}',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        '${tx.categoryName} • ${tx.paymentMethod}',
                        style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500),
                      ),
                      if (tx.notes.isNotEmpty)
                        Text(
                          'Note: ${tx.notes}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],

          if (msg.saveError != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '❌ ${msg.saveError}',
                style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _cancelProposedTransaction(msg),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Cancel', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isProcessingSave ? null : () => _confirmAndSaveTransaction(msg),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: _isProcessingSave
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Confirm & Save', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInlineEditor(AiChatMessage msg, TransactionEntity tx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Amount: ₹ ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Expanded(
              child: TextFormField(
                initialValue: tx.amount.abs().toStringAsFixed(0),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (val) {
                  final parsed = double.tryParse(val);
                  if (parsed != null && parsed > 0) {
                    final signed = tx.isIncome ? parsed : -parsed;
                    setState(() {
                      msg.pendingTransaction = tx.copyWith(amount: signed);
                    });
                  }
                },
                decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Category: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Expanded(
              child: DropdownButton<String>(
                value: Categories.defaultCategories.contains(tx.categoryName)
                    ? tx.categoryName
                    : Categories.defaultCategories.first,
                isExpanded: true,
                isDense: true,
                items: Categories.defaultCategories.map((cat) {
                  return DropdownMenuItem<String>(
                    value: cat,
                    child: Text(cat, style: const TextStyle(fontSize: 12)),
                  );
                }).toList(),
                onChanged: (newCat) {
                  if (newCat != null) {
                    setState(() {
                      msg.pendingTransaction = tx.copyWith(
                        categoryName: newCat,
                        categoryId: categoryIdForCategory(newCat),
                      );
                    });
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Notes: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Expanded(
              child: TextFormField(
                initialValue: tx.notes,
                onChanged: (val) {
                  setState(() {
                    msg.pendingTransaction = tx.copyWith(notes: val);
                  });
                },
                decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
