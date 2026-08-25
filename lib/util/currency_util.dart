import 'package:flutter/services.dart';

// KRW has no minor currency unit, so settlement amounts are rounded to whole won.
double roundCurrency(double value) {
  return value.roundToDouble();
}

String formatAmount(double amount) {
  final absolute = amount.abs();
  final numeric = absolute == absolute.truncateToDouble() ? absolute.toStringAsFixed(0) : absolute.toStringAsFixed(2);
  final parts = numeric.split('.');
  final integer = parts.first.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+(?!\d))'), (_) => ',');
  return parts.length == 1 ? integer : '$integer.${parts.last}';
}

double? parseAmount(String value) => double.tryParse(value.replaceAll(',', '').trim());

String formatCurrency(double amount) {
  return '₩${formatAmount(amount)}';
}

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final unformatted = newValue.text.replaceAll(',', '');
    if (!RegExp(r'^\d*\.?\d{0,2}$').hasMatch(unformatted)) {
      return oldValue;
    }

    final parts = unformatted.split('.');
    final integer = parts.first.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final normalizedInteger = integer.isEmpty ? '0' : integer;
    final formattedInteger = normalizedInteger.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+(?!\d))'), (_) => ',');
    final formatted = parts.length == 1 ? formattedInteger : '$formattedInteger.${parts.last}';
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: formatted.length));
  }
}
