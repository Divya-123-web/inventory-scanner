import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:inventory_scanner/utils/app_theme.dart';

/// Validation functions used by the TextFormField widgets.
/// Each function returns null when the value is valid,
/// or an error message when it is not.
class Validators {
  Validators._();

  static String? requiredText(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? productId(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Product ID is required';
    }
    if (value.trim().length > 50) {
      return 'Product ID must be 50 characters or fewer';
    }
    return null;
  }

  static String? price(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Price is required';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Enter a valid number';
    if (parsed < 0) return 'Price cannot be negative';
    return null;
  }

  /// Whole number, zero or more.
  static String? quantity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Quantity is required';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 0) return 'Quantity cannot be negative';
    return null;
  }

  /// Whole number, greater than zero (used when adding or removing stock).
  static String? positiveQuantity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter a quantity';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) return 'Enter a whole number';
    if (parsed <= 0) return 'Quantity must be greater than zero';
    return null;
  }
}

/// Formatting helpers for showing values on screen.
class Formatters {
  Formatters._();

  static String currency(double value) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(value);
  }

  static String dateTime(String isoString) {
    final parsed = DateTime.tryParse(isoString);
    if (parsed == null) return isoString;
    return DateFormat('dd MMM yyyy, hh:mm a').format(parsed);
  }
}

/// Shows a message at the bottom of the screen.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.success,
      ),
    );
}