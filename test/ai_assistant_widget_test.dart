import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/core/state/transactions_state.dart';
import 'package:pennyytrackai/data/transaction_repository.dart';
import 'package:pennyytrackai/features/ai_assistant/ai_assistant_sheet.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

class FakeTransactionRepository extends TransactionRepository {
  final List<TransactionEntity> items = [];
  bool failWrites = false;

  @override
  Future<List<TransactionEntity>> getAll() async => List.of(items);

  @override
  Future<String> insert(TransactionEntity entity) async {
    if (failWrites) throw StateError('Simulated Database Write Failure');
    items.add(entity);
    return entity.id;
  }
}

void main() {
  late FakeTransactionRepository repo;
  late TransactionsState state;

  setUp(() async {
    repo = FakeTransactionRepository();
    state = TransactionsState(repo);
    await state.ready;
  });

  tearDown(() {
    state.dispose();
  });

  Widget buildTestWidget() {
    return MaterialApp(
      home: TransactionsProvider(
        notifier: state,
        child: const Scaffold(
          body: AiAssistantSheet(),
        ),
      ),
    );
  }

  group('Phase 2 Milestone 1 - AI Assistant Widget & Confirmation UI Tests', () {
    testWidgets('L. User cancels confirmation and nothing is saved', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildTestWidget());
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(find.byType(TextField), 'I spent 250 on lunch today');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('🔴 PROPOSED EXPENSE'), findsOneWidget);
      final cancelBtn = find.text('Cancel');
      expect(cancelBtn, findsOneWidget);

      await tester.tap(cancelBtn);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Transaction Cancelled (Nothing Saved)'), findsOneWidget);
      expect(state.value, isEmpty);
      expect(repo.items, isEmpty);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('N. Successful confirmation creates exactly one transaction', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildTestWidget());
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(find.byType(TextField), 'I spent 500 for petrol today');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 300));

      final confirmBtn = find.text('Confirm & Save');
      expect(confirmBtn, findsOneWidget);

      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.value.length, 1);
      expect(repo.items.length, 1);
      expect(state.value.first.amount, -500.0);
      expect(state.value.first.categoryName, 'Fuel');

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('O. Repeated confirmation does not create duplicate transactions (Idempotency)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(buildTestWidget());
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(find.byType(TextField), 'I received 15000 salary');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 300));

      final confirmBtn = find.text('Confirm & Save');
      expect(confirmBtn, findsOneWidget);

      await tester.tap(confirmBtn, warnIfMissed: false);
      await tester.tap(confirmBtn, warnIfMissed: false);
      await tester.tap(confirmBtn, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.value.length, 1);
      expect(repo.items.length, 1);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('P. Database failure displays an error and does not report success', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      repo.failWrites = true;

      await tester.pumpWidget(buildTestWidget());
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(find.byType(TextField), 'I spent 350 on groceries');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 300));

      final confirmBtn = find.text('Confirm & Save');
      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Database write failed'), findsOneWidget);
      expect(state.value, isEmpty);
      expect(repo.items, isEmpty);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('Q. Existing transaction data remains unchanged', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      final existingTx = TransactionEntity(
        id: 'existing-tx-1',
        timestamp: DateTime(2026, 12, 1),
        amount: -1000.0,
        categoryName: 'Utilities',
        categoryId: 'cat-util',
      );
      repo.items.add(existingTx);
      await state.loadTransactions();

      await tester.pumpWidget(buildTestWidget());
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 100));

      expect(state.value.length, 1);
      expect(state.value.first.id, 'existing-tx-1');

      await tester.enterText(find.byType(TextField), 'I spent 200 on coffee today');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 350));

      final confirmBtn = find.text('Confirm & Save');
      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.value.length, 2);
      expect(state.value.any((item) => item.id == 'existing-tx-1'), isTrue);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
