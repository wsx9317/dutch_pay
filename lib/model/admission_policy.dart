class AdmissionPolicy {
  const AdmissionPolicy({this.enabled = false, this.feeAmount = 0});

  final bool enabled;
  final double feeAmount;

  AdmissionPolicy copyWith({bool? enabled, double? feeAmount}) {
    return AdmissionPolicy(enabled: enabled ?? this.enabled, feeAmount: feeAmount ?? this.feeAmount);
  }

  Map<String, dynamic> toJson() {
    return {'enabled': enabled, 'feeAmount': feeAmount};
  }

  factory AdmissionPolicy.fromJson(Map<String, dynamic> json) {
    return AdmissionPolicy(enabled: json['enabled'] as bool? ?? false, feeAmount: (json['feeAmount'] as num?)?.toDouble() ?? 0);
  }
}
