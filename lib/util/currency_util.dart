import 'package:intl/intl.dart';

double roundCurrency(double value) {
  return value >= 0 ? value.ceilToDouble() : value.floorToDouble();
}

String formatCurrency(double amount) {
  final absolute = amount.abs();
  final hasFraction = absolute != absolute.truncateToDouble();
  final formatter = NumberFormat.currency(
    locale: 'ko_KR',
    symbol: '₩',
    decimalDigits: hasFraction ? 2 : 0,
  );
  final formatted = formatter.format(absolute);
  return amount < 0 ? '-$formatted' : formatted;
}
