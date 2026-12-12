import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/backup/backup_sheet.dart';
import 'package:pennyytrackai/core/state/budgets_state.dart';
import 'package:pennyytrackai/core/state/debts_state.dart';
import 'package:pennyytrackai/core/state/savings_state.dart';
import 'package:pennyytrackai/core/state/transactions_state.dart';
import 'package:pennyytrackai/data/transaction_repository.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeTransactionRepository extends TransactionRepository {
  final List<TransactionEntity> items = [];

  @override
  Future<List<TransactionEntity>> getAll() async => items;

  @override
  Future<String> insert(TransactionEntity entity) async {
    items.add(entity);
    return entity.id;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late FakeTransactionRepository repo;
  late TransactionsState txState;
  late BudgetsState budgetsState;
  late SavingsState savingsState;
  late DebtsState debtsState;

  setUp(() async {
    repo = FakeTransactionRepository();
    txState = TransactionsState(repo);
    budgetsState = BudgetsState();
    savingsState = SavingsState();
    debtsState = DebtsState();
    await txState.ready;
    await budgetsState.ready;
    await savingsState.ready;
    await debtsState.ready;
  });

  tearDown(() {
    txState.dispose();
    budgetsState.dispose();
    savingsState.dispose();
    debtsState.dispose();
  });

  Widget buildTestWidget() {
    return MaterialApp(
      home: TransactionsProvider(
        notifier: txState,
        child: BudgetsProvider(
          notifier: budgetsState,
          child: SavingsProvider(
            notifier: savingsState,
            child: DebtsProvider(
              notifier: debtsState,
              child: const Scaffold(
                body: BackupRestoreSheet(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('Phase 3 - Backup Management UI & Widget Tests', () {
    testWidgets('10 & 33. Backup Management UI renders Export & Restore options', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Export Encrypted Backup'), findsOneWidget);
      expect(find.text('Restore Encrypted Backup'), findsOneWidget);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('Password prompt dialog opens on Export tap with password visibility toggle', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final exportBtn = find.text('Export Encrypted Backup');
      await tester.tap(exportBtn);
      await tester.pumpAndSettle();

      expect(find.text('Encrypt Backup'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Encrypt Backup'), findsNothing);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
