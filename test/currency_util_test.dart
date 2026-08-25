import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dutch_pay/util/currency_util.dart';

void main() {
  group('currency formatting', () {
    test('formats monetary amounts with thousands separators', () {
      expect(formatAmount(1234567), '1,234,567');
      expect(formatCurrency(1234567.5), '₩1,234,567.50');
    });

    test('parses a comma-formatted amount', () {
      expect(parseAmount('1,234,567.50'), 1234567.5);
    });

    test('formats monetary input as the user types', () {
      const formatter = ThousandsSeparatorInputFormatter();
      final value = formatter.formatEditUpdate(const TextEditingValue(), const TextEditingValue(text: '12345'));

      expect(value.text, '12,345');
      expect(value.selection.baseOffset, 6);
    });

    test('does not prepend a comma to six-digit won input', () {
      const formatter = ThousandsSeparatorInputFormatter();
      final value = formatter.formatEditUpdate(const TextEditingValue(), const TextEditingValue(text: '170000'));

      expect(value.text, '170,000');
      expect(value.selection.baseOffset, 7);
    });
  });
}
