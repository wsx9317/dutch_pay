class DrinkOrder {
  const DrinkOrder({
    required this.beverageType,
    required this.quantity,
    required this.unitPrice,
    required this.payer,
    required this.participants,
    this.roundNumber = 1,
  });

  final String beverageType;
  final int quantity;
  final double unitPrice;
  final String payer;
  final List<String> participants;
  final int roundNumber;

  double get totalPrice => quantity * unitPrice;

  Map<String, dynamic> toJson() {
    return {
      'beverageType': beverageType,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'payer': payer,
      'participants': participants,
      'roundNumber': roundNumber,
    };
  }

  factory DrinkOrder.fromJson(Map<String, dynamic> json) {
    return DrinkOrder(
      beverageType: json['beverageType']?.toString() ?? 'soju',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      payer: json['payer']?.toString() ?? '',
      participants: (json['participants'] as List<dynamic>? ?? const [])
          .map((participant) => participant.toString())
          .toList(),
      roundNumber: (json['roundNumber'] as num?)?.toInt() ?? 1,
    );
  }
}
