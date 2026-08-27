import 'package:flutter/services.dart';

double? parseAmount(String value) {
  final normalized = value.replaceAll(',', '').trim();
  if (normalized.isEmpty) return null;
  return double.tryParse(normalized);
}

String formatAmount(num value) {
  final rounded = value.round();
  return _groupDigits(rounded.abs().toString(), negative: rounded < 0);
}

String formatCurrency(num value) => '₩${formatAmount(value)}';

/// Settlement amounts are always whole Korean won.
double roundCurrency(num value) => value.roundToDouble();

String _groupDigits(String digits, {bool negative = false}) {
  final buffer = StringBuffer(negative ? '-' : '');
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(',');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

/// Formats a Korean-won amount while typing.  It removes existing separators
/// before grouping, so `400000` is always `400,000` — never `,400,000`.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();

    final normalized = digits.replaceFirst(RegExp(r'^0+(?=.)'), '');
    final formatted = _groupDigits(normalized);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
