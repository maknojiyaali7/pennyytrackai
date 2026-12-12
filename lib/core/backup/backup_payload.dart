import 'dart:convert';

/// Complete inventory model for PennyTrack AI backup payload.
class BackupPayload {
  final String app;
  final int version;
  final int schemaVersion;
  final String exportedAt;
  final List<Map<String, dynamic>> transactions;
  final List<Map<String, dynamic>> budgets;
  final List<Map<String, dynamic>> savingsGoals;
  final List<Map<String, dynamic>> savingsDeposits;
  final List<Map<String, dynamic>> debts;
  final List<Map<String, dynamic>> debtRepayments;
  final List<Map<String, dynamic>> receipts;
  final Map<String, String> receiptFiles; // filename -> base64
  final Map<String, dynamic> appSettings;

  const BackupPayload({
    this.app = 'PennyTrack AI',
    this.version = 1,
    this.schemaVersion = 3,
    required this.exportedAt,
    this.transactions = const [],
    this.budgets = const [],
    this.savingsGoals = const [],
    this.savingsDeposits = const [],
    this.debts = const [],
    this.debtRepayments = const [],
    this.receipts = const [],
    this.receiptFiles = const {},
    this.appSettings = const {},
  });

  Map<String, dynamic> toJson() => {
        'app': app,
        'version': version,
        'schema_version': schemaVersion,
        'exported_at': exportedAt,
        'transactions': transactions,
        'budgets': budgets,
        'savings_goals': savingsGoals,
        'savings_deposits': savingsDeposits,
        'debts': debts,
        'debt_repayments': debtRepayments,
        'receipts': receipts,
        'receipt_files': receiptFiles,
        'app_settings': appSettings,
      };

  factory BackupPayload.fromJson(Map<String, dynamic> json) {
    return BackupPayload(
      app: json['app']?.toString() ?? 'PennyTrack AI',
      version: (json['version'] as num?)?.toInt() ?? 1,
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 3,
      exportedAt: json['exported_at']?.toString() ?? DateTime.now().toIso8601String(),
      transactions: (json['transactions'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      budgets: (json['budgets'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      savingsGoals: (json['savings_goals'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      savingsDeposits: (json['savings_deposits'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      debts: (json['debts'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      debtRepayments: (json['debt_repayments'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      receipts: (json['receipts'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          const [],
      receiptFiles: json['receipt_files'] != null
          ? Map<String, String>.from(json['receipt_files'] as Map)
          : const {},
      appSettings: json['app_settings'] != null
          ? Map<String, dynamic>.from(json['app_settings'] as Map)
          : const {},
    );
  }

  String toEncodedJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}
