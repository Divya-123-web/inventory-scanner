import 'dart:convert';

/// The result of reading the text inside a scanned QR code.
class ScanResult {
  final bool isValid;
  final String productId;
  final String reason;

  const ScanResult._({
    required this.isValid,
    required this.productId,
    required this.reason,
  });

  factory ScanResult.valid(String productId) {
    return ScanResult._(isValid: true, productId: productId, reason: '');
  }

  factory ScanResult.invalid(String reason) {
    return ScanResult._(isValid: false, productId: '', reason: reason);
  }
}

/// Reads scanned QR text and extracts the product ID.
/// This class has no camera or UI code, so it is easy to test on its own.
///
/// Supported QR contents:
///   P-1001                          (plain product ID)
///   INV:P-1001  or  PRODUCT:P-1001  (prefixed product ID)
///   {"productId":"P-1001"}          (JSON; "productId", "product_id" or "id")
class ScannerService {
  ScannerService._();

  static const int maxIdLength = 50;
  static final RegExp _validIdPattern = RegExp(r'^[A-Za-z0-9._/\- ]+$');

  static ScanResult parse(String? rawValue) {
    final raw = rawValue?.trim() ?? '';

    if (raw.isEmpty) {
      return ScanResult.invalid('The QR code is empty.');
    }

    // JSON content
    if (raw.startsWith('{')) {
      return _parseJson(raw);
    }

    // Web links are not product codes
    final lower = raw.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('www.')) {
      return ScanResult.invalid(
        'This QR code is a web link, not a product code.',
      );
    }

    // Prefixed content
    String candidate = raw;
    for (final prefix in const ['inv:', 'product:']) {
      if (lower.startsWith(prefix)) {
        candidate = raw.substring(prefix.length).trim();
        break;
      }
    }

    return _validateId(candidate);
  }

  static ScanResult _parseJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return ScanResult.invalid('The QR code does not contain product data.');
      }
      for (final key in const ['productId', 'product_id', 'id']) {
        final value = decoded[key];
        if (value is String || value is num) {
          return _validateId(value.toString().trim());
        }
      }
      return ScanResult.invalid('The QR code has no product ID.');
    } catch (_) {
      return ScanResult.invalid('The QR code contains unreadable data.');
    }
  }

  static ScanResult _validateId(String id) {
    if (id.isEmpty) {
      return ScanResult.invalid('The QR code has no product ID.');
    }
    if (id.length > maxIdLength) {
      return ScanResult.invalid('The product ID in this QR code is too long.');
    }
    if (!_validIdPattern.hasMatch(id)) {
      return ScanResult.invalid(
        'This QR code is not a valid product code.',
      );
    }
    return ScanResult.valid(id);
  }
}