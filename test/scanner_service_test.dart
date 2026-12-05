import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_scanner/services/scanner_service.dart';

void main() {
  group('ScannerService.parse - valid QR codes', () {
    test('accepts a plain product ID', () {
      final result = ScannerService.parse('P-1001');
      expect(result.isValid, isTrue);
      expect(result.productId, 'P-1001');
    });

    test('trims spaces around the ID', () {
      final result = ScannerService.parse('  P-1001  ');
      expect(result.isValid, isTrue);
      expect(result.productId, 'P-1001');
    });

    test('accepts the INV: prefix', () {
      final result = ScannerService.parse('INV:P-1002');
      expect(result.isValid, isTrue);
      expect(result.productId, 'P-1002');
    });

    test('accepts the product: prefix in lower case', () {
      final result = ScannerService.parse('product:P-5');
      expect(result.isValid, isTrue);
      expect(result.productId, 'P-5');
    });

    test('accepts JSON with productId', () {
      final result = ScannerService.parse('{"productId":"P-1003"}');
      expect(result.isValid, isTrue);
      expect(result.productId, 'P-1003');
    });

    test('accepts JSON with a numeric id', () {
      final result = ScannerService.parse('{"id": 42}');
      expect(result.isValid, isTrue);
      expect(result.productId, '42');
    });
  });

  group('ScannerService.parse - invalid QR codes', () {
    test('rejects null', () {
      expect(ScannerService.parse(null).isValid, isFalse);
    });

    test('rejects an empty value', () {
      expect(ScannerService.parse('').isValid, isFalse);
    });

    test('rejects a whitespace-only value', () {
      expect(ScannerService.parse('   ').isValid, isFalse);
    });

    test('rejects a web link', () {
      final result = ScannerService.parse('https://example.com');
      expect(result.isValid, isFalse);
      expect(result.reason, contains('web link'));
    });

    test('rejects broken JSON', () {
      expect(ScannerService.parse('{"productId": ').isValid, isFalse);
    });

    test('rejects JSON without an ID', () {
      expect(ScannerService.parse('{"name":"Pen"}').isValid, isFalse);
    });

    test('rejects an ID with special characters', () {
      expect(ScannerService.parse('hello@#\$%').isValid, isFalse);
    });

    test('rejects an ID longer than 50 characters', () {
      final longId = 'A' * 51;
      expect(ScannerService.parse(longId).isValid, isFalse);
    });

    test('accepts an ID of exactly 50 characters', () {
      final okId = 'A' * 50;
      expect(ScannerService.parse(okId).isValid, isTrue);
    });
  });
}