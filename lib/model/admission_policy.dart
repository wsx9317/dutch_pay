class AdmissionPolicy {
  const AdmissionPolicy({
    this.enabled = false,
    this.feeAmount = 0,
    this.chargedMembers = const [],
  });

  final bool enabled;
  final double feeAmount;
  final List<String> chargedMembers;

  AdmissionPolicy copyWith({
    bool? enabled,
    double? feeAmount,
    List<String>? chargedMembers,
  }) {
    return AdmissionPolicy(
      enabled: enabled ?? this.enabled,
      feeAmount: feeAmount ?? this.feeAmount,
      chargedMembers: chargedMembers ?? this.chargedMembers,
    );
  }

  List<String> applicableMembers(List<String> memberNames) {
    if (!enabled) {
      return const [];
    }

    final validMembers = memberNames.toSet();
    final charged = chargedMembers.where(validMembers.contains).toSet();
    return memberNames.where(charged.contains).toList();
  }

  double totalCost(List<String> memberNames) {
    if (!enabled || feeAmount <= 0) {
      return 0;
    }

    return feeAmount * applicableMembers(memberNames).length;
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'feeAmount': feeAmount,
      'chargedMembers': chargedMembers,
    };
  }

  factory AdmissionPolicy.fromJson(Map<String, dynamic> json) {
    return AdmissionPolicy(
      enabled: json['enabled'] as bool? ?? false,
      feeAmount: (json['feeAmount'] as num?)?.toDouble() ?? 0,
      chargedMembers: (json['chargedMembers'] as List<dynamic>? ?? const [])
          .map((member) => member.toString())
          .toList(),
    );
  }
}
