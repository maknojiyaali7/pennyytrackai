import '../entities/extracted_receipt_data.dart';

/// Pure, deterministic OCR text parser for financial receipts.
class ReceiptOcrParser {
  const ReceiptOcrParser._();

  static ExtractedReceiptData parseText(String rawText) {
    final trimmedText = rawText.trim();
    if (trimmedText.isEmpty) {
      return const ExtractedReceiptData(
        rawText: '',
        merchantName: 'Unknown Store',
        totalAmount: null,
        confidence: 0.0,
        isReadable: false,
        errorMessage: 'No readable text detected in receipt image.',
        uncertainFields: ['totalAmount', 'merchantName', 'receiptDate'],
      );
    }

    final lines = trimmedText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      return ExtractedReceiptData(
        rawText: trimmedText,
        merchantName: 'Unknown Store',
        totalAmount: null,
        confidence: 0.0,
        isReadable: false,
        errorMessage: 'Receipt image contains no legible text lines.',
        uncertainFields: const ['totalAmount', 'merchantName', 'receiptDate'],
      );
    }

    // 1. Merchant Extraction
    final merchant = _extractMerchant(lines);

    // 2. Amounts Extraction (Total, Subtotal, Tax, Discount)
    final ParsedAmounts amounts = _extractAmounts(lines);

    // 3. Date Extraction
    final DateTime? receiptDate = _extractDate(trimmedText);

    // 4. Currency Extraction
    final String currency = _extractCurrency(trimmedText);

    // 5. Category Suggestion
    final String category = _suggestCategory(trimmedText, merchant);

    // 6. Line Items Extraction
    final List<ReceiptLineItem> lineItems = _extractLineItems(lines);

    // Build list of uncertain fields
    final uncertain = <String>[];
    if (amounts.total == null || amounts.isTotalAmbiguous) {
      uncertain.add('totalAmount');
    }
    if (receiptDate == null) {
      uncertain.add('receiptDate');
    }
    if (merchant == 'Unknown Store' || merchant.isEmpty) {
      uncertain.add('merchantName');
    }

    // Calculate heuristic confidence score
    double confidence = 1.0;
    if (amounts.total == null) confidence -= 0.4;
    if (receiptDate == null) confidence -= 0.2;
    if (merchant == 'Unknown Store') confidence -= 0.2;
    if (amounts.isTotalAmbiguous) confidence -= 0.2;
    if (confidence < 0.0) confidence = 0.0;

    return ExtractedReceiptData(
      rawText: trimmedText,
      merchantName: merchant,
      totalAmount: amounts.total,
      subtotal: amounts.subtotal,
      taxAmount: amounts.tax,
      discountAmount: amounts.discount,
      receiptDate: receiptDate,
      currency: currency,
      suggestedCategory: category,
      lineItems: lineItems,
      confidence: confidence,
      uncertainFields: uncertain,
      isReadable: true,
    );
  }

  // --- Merchant Extraction ---

  static String _extractMerchant(List<String> lines) {
    // Known brands lookup
    final knownBrands = [
      'dmart', 'd-mart', 'reliance smart', 'reliance fresh', 'big bazaar',
      'apollo pharmacy', 'starbucks', 'zomato', 'swiggy', 'decathlon',
      'shoppers stop', 'croma', 'vijay sales', 'pantaloons', 'westside',
      'mcdonald', 'domino', 'kfc', 'burger king', 'subway', 'shell',
      'hp petrol', 'indian oil', 'bharat petroleum', 'spencer', 'more megamart',
      'jiomart', 'blinkit', 'zepto', 'instamart', 'nature basket',
    ];

    for (final line in lines.take(6)) {
      final lower = line.toLowerCase();
      for (final brand in knownBrands) {
        if (lower.contains(brand)) {
          return line;
        }
      }
    }

    // Filter out common header noise
    for (final line in lines.take(5)) {
      final lower = line.toLowerCase();
      if (_isHeaderNoise(lower)) continue;
      // Return first clean line with alphabetic characters
      if (RegExp(r'[a-zA-Z]{3,}').hasMatch(line)) {
        return line;
      }
    }

    return 'Unknown Store';
  }

  static bool _isHeaderNoise(String lower) {
    return lower.contains('tax invoice') ||
        lower.contains('receipt') ||
        lower.contains('bill no') ||
        lower.contains('invoice') ||
        lower.contains('cash memo') ||
        lower.contains('welcome') ||
        lower.contains('thank you') ||
        lower.contains('gstin') ||
        lower.contains('tel:') ||
        lower.contains('ph:') ||
        lower.contains('phone') ||
        lower.contains('date:') ||
        lower.contains('time:');
  }

  // --- Amounts Extraction ---

  static ParsedAmounts _extractAmounts(List<String> lines) {
    double? total;
    double? subtotal;
    double? tax;
    double? discount;
    bool isTotalAmbiguous = false;

    final candidateNumbers = <double>[];

    for (final line in lines) {
      final lower = line.toLowerCase();

      // Extract numeric candidates from line, excluding phone/GSTIN numbers
      final lineAmount = _extractAmountFromLine(line);
      if (lineAmount != null && lineAmount > 0) {
        candidateNumbers.add(lineAmount);

        // Check for explicitly labeled Total line
        if (_isTotalLabel(lower)) {
          // Explicit total keyword line takes priority
          total = lineAmount;
        } else if (lower.contains('subtotal') || lower.contains('sub total') || lower.contains('net total')) {
          subtotal = lineAmount;
        } else if (lower.contains('tax') || lower.contains('gst') || lower.contains('cgst') || lower.contains('sgst') || lower.contains('vat')) {
          tax = lineAmount;
        } else if (lower.contains('discount') || lower.contains('savings') || lower.contains('off') || lower.contains('less')) {
          discount = lineAmount;
        }
      }
    }

    // If total was not explicitly labeled, check candidate numbers safely (Rule 4 & 7)
    if (total == null && candidateNumbers.isNotEmpty) {
      // Filter out reasonable prices vs phone numbers (> 1,000,000 is likely account/phone/invoice ID)
      final validPrices = candidateNumbers.where((n) => n > 0 && n < 1000000).toList();

      if (validPrices.length == 1) {
        total = validPrices.single;
      } else if (validPrices.length > 1) {
        // If there are multiple numbers without an explicit "Total" label,
        // mark total as ambiguous to prevent silently picking wrong amount!
        isTotalAmbiguous = true;
        total = null; // Forces manual user review
      }
    }

    return ParsedAmounts(
      total: total,
      subtotal: subtotal,
      tax: tax,
      discount: discount,
      isTotalAmbiguous: isTotalAmbiguous,
    );
  }

  static bool _isTotalLabel(String lower) {
    return (lower.contains('total') ||
            lower.contains('payable') ||
            lower.contains('grand total') ||
            lower.contains('amount due') ||
            lower.contains('total paid') ||
            lower.contains('final amount') ||
            lower.contains('net amount') ||
            lower.contains('bal due')) &&
        !lower.contains('subtotal') &&
        !lower.contains('sub total');
  }

  static double? _extractAmountFromLine(String line) {
    // Avoid phone numbers (10 digits starting with 6-9) or GSTINs
    if (RegExp(r'\b[6-9]\d{9}\b').hasMatch(line) ||
        RegExp(r'\b\d{2}[A-Z]{5}\d{4}[A-Z]{1}[A-Z0-9]{3}\b').hasMatch(line)) {
      return null;
    }

    // Match currency amounts like 1,850.00, ₹ 500.50, Rs. 250, 150.00
    final match = RegExp(r'(?:₹|rs\.?|inr)?\s*(\d{1,3}(?:,\d{3})*(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)\b', caseSensitive: false).firstMatch(line);
    if (match != null) {
      final str = match.group(1)!.replaceAll(',', '');
      final val = double.tryParse(str);
      if (val != null && val.isFinite && val > 0) {
        return val;
      }
    }
    return null;
  }

  // --- Date Extraction ---

  static DateTime? _extractDate(String text) {
    // Matches dd/mm/yyyy, dd-mm-yyyy, yyyy-mm-dd, dd MMM yyyy, dd-MMM-yyyy (e.g., 09/12/2026, 15-Nov-2026)
    final dateRegExes = [
      RegExp(r'\b(\d{1,2})[/.-](\d{1,2})[/.-](\d{2,4})\b'),
      RegExp(r'\b(\d{4})[/.-](\d{1,2})[/.-](\d{1,2})\b'),
      RegExp(r'\b(\d{1,2})[\s/-]+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*[\s/-]+(\d{2,4})\b', caseSensitive: false),
    ];

    for (final regex in dateRegExes) {
      final match = regex.firstMatch(text);
      if (match != null) {
        try {
          if (match.groupCount == 3) {
            final part1 = match.group(1)!;
            final part2 = match.group(2)!;
            final part3 = match.group(3)!;

            if (RegExp(r'^\d+$').hasMatch(part1) && RegExp(r'^\d+$').hasMatch(part2) && RegExp(r'^\d+$').hasMatch(part3)) {
              var p1 = int.parse(part1);
              var p2 = int.parse(part2);
              var p3 = int.parse(part3);

              if (p1 > 1000) {
                // yyyy-mm-dd
                return DateTime(p1, p2.clamp(1, 12), p3.clamp(1, 31));
              } else {
                // dd-mm-yyyy
                if (p3 < 100) p3 += 2000;
                return DateTime(p3, p2.clamp(1, 12), p1.clamp(1, 31));
              }
            } else {
              // Month name format (e.g. 09 Dec 2026)
              final day = int.parse(part1);
              final monthStr = part2.toLowerCase();
              var year = int.parse(part3);
              if (year < 100) year += 2000;
              final month = _monthToNum(monthStr);
              return DateTime(year, month, day.clamp(1, 31));
            }
          }
        } catch (_) {}
      }
    }

    return null;
  }

  static int _monthToNum(String month) {
    if (month.startsWith('jan')) return 1;
    if (month.startsWith('feb')) return 2;
    if (month.startsWith('mar')) return 3;
    if (month.startsWith('apr')) return 4;
    if (month.startsWith('may')) return 5;
    if (month.startsWith('jun')) return 6;
    if (month.startsWith('jul')) return 7;
    if (month.startsWith('aug')) return 8;
    if (month.startsWith('sep')) return 9;
    if (month.startsWith('oct')) return 10;
    if (month.startsWith('nov')) return 11;
    if (month.startsWith('dec')) return 12;
    return 1;
  }

  // --- Currency Extraction ---

  static String _extractCurrency(String text) {
    if (text.contains('₹') || text.toLowerCase().contains('inr') || text.toLowerCase().contains('rs.')) {
      return 'INR';
    }
    if (text.contains('\$') || text.toLowerCase().contains('usd')) {
      return 'USD';
    }
    if (text.contains('€') || text.toLowerCase().contains('eur')) {
      return 'EUR';
    }
    return 'INR'; // Expected currency for Indian receipts
  }

  // --- Category Suggestion ---

  static String _suggestCategory(String text, String merchant) {
    final lower = '$text $merchant'.toLowerCase();

    if (lower.contains('dmart') || lower.contains('grocery') || lower.contains('supermarket') || lower.contains('bazaar') || lower.contains('milk') || lower.contains('mart')) {
      return 'Groceries';
    }
    if (lower.contains('cafe') || lower.contains('coffee') || lower.contains('starbucks') || lower.contains('tea')) {
      return 'Cafes';
    }
    if (lower.contains('restaurant') || lower.contains('dinner') || lower.contains('lunch') || lower.contains('food') || lower.contains('mcdonald') || lower.contains('pizza')) {
      return 'Restaurant';
    }
    if (lower.contains('zomato') || lower.contains('swiggy') || lower.contains('delivery')) {
      return 'Food Delivery';
    }
    if (lower.contains('petrol') || lower.contains('fuel') || lower.contains('diesel') || lower.contains('shell') || lower.contains('hp')) {
      return 'Fuel';
    }
    if (lower.contains('pharmacy') || lower.contains('apollo') || lower.contains('medicine') || lower.contains('health') || lower.contains('doctor')) {
      return 'Medicine';
    }
    if (lower.contains('clothing') || lower.contains('apparel') || lower.contains('shoppers') || lower.contains('westside') || lower.contains('pantaloons')) {
      return 'Clothing';
    }
    if (lower.contains('electronics') || lower.contains('croma') || lower.contains('vijay sales')) {
      return 'Electronics';
    }
    if (lower.contains('electricity') || lower.contains('water') || lower.contains('bill') || lower.contains('utility')) {
      return 'Utilities';
    }

    return 'Groceries';
  }

  // --- Line Items Extraction ---

  static List<ReceiptLineItem> _extractLineItems(List<String> lines) {
    final items = <ReceiptLineItem>[];

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (_isHeaderNoise(lower) || _isTotalLabel(lower)) continue;

      // Check if line has item description + price (e.g., "Milk 1L 60.00")
      final match = RegExp(r'^([A-Za-z0-9\s/.-]{3,})\s+(?:₹|rs\.?)?\s*(\d+(?:\.\d{1,2})?)$').firstMatch(line);
      if (match != null) {
        final desc = match.group(1)!.trim();
        final price = double.tryParse(match.group(2)!);
        if (desc.isNotEmpty && price != null && price > 0 && price < 100000) {
          items.add(ReceiptLineItem(description: desc, amount: price));
        }
      }
    }

    return items;
  }
}

class ParsedAmounts {
  final double? total;
  final double? subtotal;
  final double? tax;
  final double? discount;
  final bool isTotalAmbiguous;

  const ParsedAmounts({
    this.total,
    this.subtotal,
    this.tax,
    this.discount,
    this.isTotalAmbiguous = false,
  });
}
