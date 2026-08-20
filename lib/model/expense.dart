class Expense {
  const Expense({
    required this.title,
    required this.payer,
    required this.amount,
    required this.participants,
    this.roundNumber = 1,
  });

  final String title;
  final String payer;
  final double amount;
  final List<String> participants;
  final int roundNumber;

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'payer': payer,
      'amount': amount,
      'participants': participants,
      'roundNumber': roundNumber,
    };
  }

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      title: json['title']?.toString() ?? '',
      payer: json['payer']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      participants: (json['participants'] as List<dynamic>? ?? const [])
          .map((participant) => participant.toString())
          .toList(),
      roundNumber: (json['roundNumber'] as num?)?.toInt() ?? 1,
    );
  }
}
