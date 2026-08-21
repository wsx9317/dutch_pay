class AdmissionPolicy {
  const AdmissionPolicy({this.enabled = false, this.feeAmount = 0, this.chargedMembers = const [], this.excludedMembers = const []});

  final bool enabled;
  final double feeAmount;
  final List<String> chargedMembers;
  final List<String> excludedMembers;

  AdmissionPolicy copyWith({bool? enabled, double? feeAmount, List<String>? chargedMembers, List<String>? excludedMembers}) {
    return AdmissionPolicy(
      enabled: enabled ?? this.enabled,
      feeAmount: feeAmount ?? this.feeAmount,
      chargedMembers: chargedMembers ?? this.chargedMembers,
      excludedMembers: excludedMembers ?? this.excludedMembers,
    );
  }

  List<String> applicableMembers(List<String> memberNames, {Iterable<String> additionalExcludedMembers = const []}) {
    if (!enabled) {
      return const [];
    }

    final validMembers = memberNames.toSet();
    final excluded = {...excludedMembers.where(validMembers.contains), ...additionalExcludedMembers.where(validMembers.contains)};
    final charged = chargedMembers.where(validMembers.contains).toSet();
    return memberNames.where((member) => charged.contains(member) && !excluded.contains(member)).toList();
  }

  double totalCost(List<String> memberNames, {Iterable<String> additionalExcludedMembers = const []}) {
    if (!enabled || feeAmount <= 0) {
      return 0;
    }

    return feeAmount * applicableMembers(memberNames, additionalExcludedMembers: additionalExcludedMembers).length;
  }

  Map<String, dynamic> toJson() {
    return {'enabled': enabled, 'feeAmount': feeAmount, 'chargedMembers': chargedMembers, 'excludedMembers': excludedMembers};
  }

  factory AdmissionPolicy.fromJson(Map<String, dynamic> json) {
    return AdmissionPolicy(
      enabled: json['enabled'] as bool? ?? false,
      feeAmount: (json['feeAmount'] as num?)?.toDouble() ?? 0,
      chargedMembers: (json['chargedMembers'] as List<dynamic>? ?? const []).map((member) => member.toString()).toList(),
      excludedMembers: (json['excludedMembers'] as List<dynamic>? ?? const []).map((member) => member.toString()).toList(),
    );
  }
}
