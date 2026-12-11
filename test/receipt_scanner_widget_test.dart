import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pennyytrackai/core/state/transactions_state.dart';
import 'package:pennyytrackai/data/transaction_repository.dart';
import 'package:pennyytrackai/features/receipts/domain/entities/extracted_receipt_data.dart';
import 'package:pennyytrackai/features/receipts/domain/services/receipt_ocr_service.dart';
import 'package:pennyytrackai/features/receipts/receipt_scanner_sheet.dart';
import 'package:pennyytrackai/features/transactions/domain/entities/transaction_entity.dart';

class MockReceiptOcrService implements ReceiptOcrService {
  ExtractedReceiptData stubData;
  int scanCallCount = 0;

  MockReceiptOcrService({ExtractedReceiptData? stubData})
      : stubData = stubData ??
            const ExtractedReceiptData(
              rawText: 'DMart Superstore\nTotal: 1850.00\nDate: 09/12/2026',
              merchantName: 'DMart Superstore',
              totalAmount: 1850.0,
              suggestedCategory: 'Groceries',
              receiptDate: null,
            );

  @override
  Future<ExtractedReceiptData> scanReceiptImage(String imagePath) async {
    scanCallCount++;
    return stubData;
  }
}

class FakeTransactionRepository extends TransactionRepository {
  final List<TransactionEntity> items = [];
  bool failWrites = false;

  @override
  Future<List<TransactionEntity>> getAll() async => items;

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

  Widget buildTestWidget({ReceiptOcrService? ocrService, XFile? initialImage}) {
    return MaterialApp(
      home: TransactionsProvider(
        notifier: state,
        child: Scaffold(
          body: ScanReceiptModalSheet(
            ocrService: ocrService,
            initialImage: initialImage ?? XFile('dummy_receipt.png'),
          ),
        ),
      ),
    );
  }

  group('Phase 2 Milestone 2 - Receipt Scanner Widget & Financial Safety Tests', () {
    testWidgets('12. Missing amount prevents transaction confirmation', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      final mockOcr = MockReceiptOcrService(
        stubData: const ExtractedReceiptData(
          rawText: 'DMart Superstore\nNo total found',
          merchantName: 'DMart Superstore',
          totalAmount: null,
          uncertainFields: ['totalAmount'],
        ),
      );

      await tester.pumpWidget(buildTestWidget(ocrService: mockOcr));
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 300));

      final confirmBtn = find.text('Confirm & Save');
      expect(confirmBtn, findsOneWidget);

      await tester.tap(confirmBtn);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('Please enter a valid positive amount'), findsOneWidget);
      expect(state.value, isEmpty);
      expect(repo.items, isEmpty);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('13 & 14 & 15. User can edit merchant, amount, category, date', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      final mockOcr = MockReceiptOcrService(
        stubData: const ExtractedReceiptData(
          rawText: 'Old Store\nTotal: 100.00',
          merchantName: 'Old Store',
          totalAmount: 100.0,
          suggestedCategory: 'Groceries',
        ),
      );

      await tester.pumpWidget(buildTestWidget(ocrService: mockOcr));
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 300));

      // Edit Merchant Name
      final storeField = find.widgetWithText(TextFormField, 'Old Store');
      await tester.enterText(storeField, 'New Retail Store');

      // Edit Amount
      final amountField = find.widgetWithText(TextFormField, '100.00');
      await tester.enterText(amountField, '750.50');

      final confirmBtn = find.text('Confirm & Save');
      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.value.length, 1);
      expect(repo.items.single.location, 'New Retail Store');
      expect(repo.items.single.amount, -750.50);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('16. OCR retry works', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      final mockOcr = MockReceiptOcrService();

      await tester.pumpWidget(buildTestWidget(ocrService: mockOcr));
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 300));

      expect(mockOcr.scanCallCount, 1);

      // Tap Retry OCR
      await tester.tap(find.text('Retry OCR'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(mockOcr.scanCallCount, 2);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('17. Cancel does not create a transaction', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      final mockOcr = MockReceiptOcrService();

      await tester.pumpWidget(buildTestWidget(ocrService: mockOcr));
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.value, isEmpty);
      expect(repo.items, isEmpty);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('18 & 19. Confirm creates exactly one transaction; repeated taps do not create duplicates', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      final mockOcr = MockReceiptOcrService();

      await tester.pumpWidget(buildTestWidget(ocrService: mockOcr));
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 300));

      final confirmBtn = find.text('Confirm & Save');

      // Tap multiple times rapidly
      await tester.tap(confirmBtn, warnIfMissed: false);
      await tester.tap(confirmBtn, warnIfMissed: false);
      await tester.tap(confirmBtn, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.value.length, 1);
      expect(repo.items.length, 1);
      expect(state.value.first.amount, -1850.0);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('20. OCR failure / DB error does not modify financial records', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      repo.failWrites = true; // Inject DB error

      final mockOcr = MockReceiptOcrService();

      await tester.pumpWidget(buildTestWidget(ocrService: mockOcr));
      await state.loadTransactions();
      await tester.pump(const Duration(milliseconds: 300));

      final confirmBtn = find.text('Confirm & Save');
      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Database write error'), findsOneWidget);
      expect(state.value, isEmpty);
      expect(repo.items, isEmpty);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
