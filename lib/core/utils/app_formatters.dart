import 'package:flutter/services.dart';

class AppFormatters {
  AppFormatters._();

  static String labelFromKey(String value) {
    final String normalized = value
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');

    if (normalized.isEmpty) {
      return '-';
    }

    const Map<String, String> fixedLabels = <String, String>{
      'dni': 'DNI',
      'ruc': 'RUC',
      'api': 'API',
      'sunat': 'SUNAT',
      'admin': 'Administrador',
      'kg': 'kg',
      'g': 'g',
      'l': 'L',
      'ml': 'ml',
    };

    return normalized
        .split(' ')
        .map((String word) {
          final String lower = word.toLowerCase();

          if (fixedLabels.containsKey(lower)) {
            return fixedLabels[lower]!;
          }

          if (word.isEmpty) {
            return word;
          }

          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  static String currency(num value) {
    return 'S/ ${value.toStringAsFixed(2)}';
  }

  static String quantity(num value, String unit) {
    final double decimalValue = value.toDouble();

    final String formattedValue = decimalValue % 1 == 0
        ? decimalValue.toInt().toString()
        : decimalValue.toStringAsFixed(2);

    return '$formattedValue ${labelFromKey(unit)}';
  }

  static num parseDecimal(String value) {
    final String normalized = value
        .trim()
        .replaceAll('S/', '')
        .replaceAll(',', '')
        .replaceAll(' ', '');

    return num.tryParse(normalized) ?? 0;
  }

  static bool isValidDecimalInput(String value) {
    final String normalized = value
        .trim()
        .replaceAll('S/', '')
        .replaceAll(',', '')
        .replaceAll(' ', '');

    return RegExp(r'^\d+(\.\d+)?$').hasMatch(normalized);
  }
}

class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({this.decimalDigits = 2});

  final int decimalDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String text = newValue.text;

    if (text.isEmpty) {
      return newValue;
    }

    if (!RegExp(r'^\d*\.?\d*$').hasMatch(text)) {
      return oldValue;
    }

    if ('.'.allMatches(text).length > 1) {
      return oldValue;
    }

    final int dotIndex = text.indexOf('.');

    if (dotIndex >= 0) {
      final int decimals = text.length - dotIndex - 1;

      if (decimals > decimalDigits) {
        return oldValue;
      }
    }

    return newValue;
  }
}
