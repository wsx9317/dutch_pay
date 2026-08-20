class AccountInfo {
  const AccountInfo({
    this.holderName = '',
    this.bankName = '',
    this.accountNumber = '',
  });

  final String holderName;
  final String bankName;
  final String accountNumber;

  bool get isComplete {
    return holderName.trim().isNotEmpty &&
        bankName.trim().isNotEmpty &&
        accountNumber.trim().isNotEmpty;
  }

  AccountInfo copyWith({
    String? holderName,
    String? bankName,
    String? accountNumber,
  }) {
    return AccountInfo(
      holderName: holderName ?? this.holderName,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'holderName': holderName,
      'bankName': bankName,
      'accountNumber': accountNumber,
    };
  }

  factory AccountInfo.fromJson(Map<String, dynamic> json) {
    return AccountInfo(
      holderName: json['holderName']?.toString() ?? '',
      bankName: json['bankName']?.toString() ?? '',
      accountNumber: json['accountNumber']?.toString() ?? '',
    );
  }
}
