import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../entities/extracted_receipt_data.dart';
import 'receipt_ocr_parser.dart';

abstract interface class ReceiptOcrService {
  Future<ExtractedReceiptData> scanReceiptImage(String imagePath);
}

/// Google ML Kit on-device text recognition implementation.
class MlKitReceiptOcrService implements ReceiptOcrService {
  final TextRecognizer _textRecognizer;

  MlKitReceiptOcrService({TextRecognizer? textRecognizer})
      : _textRecognizer = textRecognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  @override
  Future<ExtractedReceiptData> scanReceiptImage(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        return const ExtractedReceiptData(
          rawText: '',
          merchantName: 'Unknown Store',
          totalAmount: null,
          confidence: 0.0,
          isReadable: false,
          errorMessage: 'Image file does not exist or was deleted.',
          uncertainFields: ['totalAmount', 'merchantName', 'receiptDate'],
        );
      }

      final inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

      final rawText = recognizedText.text;
      if (rawText.trim().isEmpty) {
        return const ExtractedReceiptData(
          rawText: '',
          merchantName: 'Unknown Store',
          totalAmount: null,
          confidence: 0.0,
          isReadable: false,
          errorMessage: 'No text recognized in receipt image.',
          uncertainFields: ['totalAmount', 'merchantName', 'receiptDate'],
        );
      }

      return ReceiptOcrParser.parseText(rawText);
    } catch (e) {
      return ExtractedReceiptData(
        rawText: '',
        merchantName: 'Unknown Store',
        totalAmount: null,
        confidence: 0.0,
        isReadable: false,
        errorMessage: 'OCR Processing Error: ${e.toString()}',
        uncertainFields: const ['totalAmount', 'merchantName', 'receiptDate'],
      );
    }
  }

  Future<void> dispose() async {
    await _textRecognizer.close();
  }
}
