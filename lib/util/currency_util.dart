double roundCurrency(double value) {
  return double.parse(value.toStringAsFixed(2));
}

String formatCurrency(double amount) {
  final absolute = amount.abs();
  final hasFraction = absolute != absolute.truncateToDouble();
  final numeric = hasFraction
      ? absolute.toStringAsFixed(2)
      : absolute.toStringAsFixed(0);
  return '₩$numeric';
}
