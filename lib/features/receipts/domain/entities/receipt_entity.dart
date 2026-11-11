/// Represents a scanned receipt with OCR data
class ReceiptEntity {
  final String id;
  
  /// Image filename or path
  final String imageFilename;
  
  /// Path to the image file
  final String? imagePath;
  
  /// Mimetype of uploaded image (if available)
  final String? imageMimeType;
  
  /// Original receipt data from OCR/parser
  final Map<String, dynamic> parsedData;
  
  /// Confidence score for parsed fields (0-1)
  final double parsingConfidence;
  
  /// Status of receipt processing
  final ReceiptStatus status;

  const ReceiptEntity({
    required this.id,
    required this.imageFilename,
    this.imagePath,
    this.imageMimeType,
    required this.parsedData,
    this.parsingConfidence = 1.0,
    this.status = ReceiptStatus.pending,
  });

  /// Extract basic info for display
  String get merchantName => parsedData['merchant']?.toString().toLowerCase() ?? 'Unknown';
  
  /// Get transaction date from receipt
  DateTime? get receiptDate {
    if (parsedData.containsKey('date')) {
      try {
        var dateStr = parsedData['date'].toString();
        final parsed = _tryParse(dateStr);
        if (parsed != null) return parsed;
      } catch (_) {}
    }
    return null;
  }

  /// Get amount from receipt
  double? get amount {
    var total = parsedData['total'] as num?;
    if (total != null) return total.toDouble();
    return null;
  }

  /// Attempt to parse date string
  DateTime? _tryParse(String dateString) {
    try {
      var regex = RegExp(r'(\d{4})[-/](\d{1,2})[-/](\d{1,2})');
      final match = regex.firstMatch(dateString);
      
      if (match != null) {
        var year = int.tryParse(match.group(1)!);
        var month = int.tryParse(match.group(2)!);
        var day = int.tryParse(match.group(3)!);
        
        if (year != null && month != null && day != null) {
          return DateTime(year, month, day);
        }
      }
    } catch (_) {}
    
    return null;
  }

  @override
  String toString() {
    return 'Receipt: $imageFilename${receiptDate != null ? ' ($receiptDate)' : ''} - ${status.name}';
  }
}

/// Receipt processing statuses
enum ReceiptStatus {
  pending,       // Scanned but not processed
  parsingInProgress, // OCR in progress
  processed,     // Fully parsed and linked to transaction
  failed,        // Parsing failed with errors
}
