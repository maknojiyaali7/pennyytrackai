import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/features/receipts/domain/services/receipt_ocr_parser.dart';
import 'package:pennyytrackai/features/receipts/domain/services/receipt_ocr_service.dart';

void main() {
  group('Phase 2 Milestone 2 - Receipt OCR Text Parser Unit Tests', () {
    test('1 & 4 & 5. OCR recognizes valid text, merchant, and total amount', () {
      const sampleText = '''
DMart Superstore
Tax Invoice
Date: 09/12/2026
Tel: 9876543210
Item 1: Milk 1L  60.00
Item 2: Bread  40.00
Subtotal: 100.00
GST 5%: 5.00
Total Amount: 105.00
Thank you for shopping!
''';

      final res = ReceiptOcrParser.parseText(sampleText);

      expect(res.isReadable, isTrue);
      expect(res.merchantName, 'DMart Superstore');
      expect(res.totalAmount, 105.0);
      expect(res.suggestedCategory, 'Groceries');
      expect(res.currency, 'INR');
    });

    test('2. Empty image or no recognized text is handled', () {
      final res = ReceiptOcrParser.parseText('');

      expect(res.isReadable, isFalse);
      expect(res.totalAmount, isNull);
      expect(res.merchantName, 'Unknown Store');
      expect(res.errorMessage, contains('No readable text'));
    });

    test('3. Corrupted image exception handling', () async {
      final service = MlKitReceiptOcrService();
      final res = await service.scanReceiptImage('/non_existent/corrupted_image.png');

      expect(res.isReadable, isFalse);
      expect(res.totalAmount, isNull);
      expect(res.errorMessage, contains('Image file does not exist'));
    });

    test('6. Date extraction for various formats', () {
      const text1 = 'Starbucks Coffee\nDate: 09/12/2026\nTotal: 250.00';
      const text2 = 'Apollo Pharmacy\nDate: 15-Nov-2026\nTotal: 450.00';

      final res1 = ReceiptOcrParser.parseText(text1);
      final res2 = ReceiptOcrParser.parseText(text2);

      expect(res1.receiptDate, DateTime(2026, 12, 9));
      expect(res2.receiptDate, DateTime(2026, 11, 15));
    });

    test('7. Currency extraction', () {
      const textINR = 'Reliance Smart\nTotal: ₹ 1850.00';
      const textUSD = 'Walmart\nTotal: \$ 45.50 USD';

      expect(ReceiptOcrParser.parseText(textINR).currency, 'INR');
      expect(ReceiptOcrParser.parseText(textUSD).currency, 'USD');
    });

    test('8 & 9. Subtotal, tax, discount distinction', () {
      const sample = '''
Croma Electronics
Item: Headphones 2000.00
Subtotal: 2000.00
Discount: 200.00
Tax (GST): 324.00
Amount Payable: 2124.00
''';

      final res = ReceiptOcrParser.parseText(sample);

      expect(res.totalAmount, 2124.0);
      expect(res.subtotal, 2000.0);
      expect(res.discountAmount, 200.0);
      expect(res.taxAmount, 324.0);
    });

    test('10 & 11. Multiple numeric values without explicit label marked uncertain', () {
      const ambiguousText = '''
Random Store
Tel: 9876543210
Invoice: 88764
Line 1: 150.00
Line 2: 250.00
Line 3: 400.00
''';

      final res = ReceiptOcrParser.parseText(ambiguousText);

      // Multiple candidate numbers without explicit "Total" label
      // Should mark totalAmount as uncertain to force manual review
      expect(res.totalAmount, isNull);
      expect(res.isAmountUncertain, isTrue);
      expect(res.uncertainFields, contains('totalAmount'));
    });
  });
}
