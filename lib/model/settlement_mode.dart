enum SettlementMode {
  equal,
  drinkerAware,
}

extension SettlementModeX on SettlementMode {
  static SettlementMode fromName(String? rawValue) {
    return SettlementMode.values.firstWhere(
      (mode) => mode.name == rawValue,
      orElse: () => SettlementMode.equal,
    );
  }
}
