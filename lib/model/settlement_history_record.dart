import 'account_info.dart';
import 'drink_order.dart';
import 'expense.dart';
import 'member.dart';
import 'settlement.dart';
import 'settlement_mode.dart';

class SettlementHistoryRecord {
  const SettlementHistoryRecord({
    required this.id,
    required this.createdAt,
    required this.mode,
    required this.people,
    required this.expenses,
    required this.drinkOrders,
    required this.settlements,
    required this.participationFeeByMember,
    required this.roundMembersByRound,
    required this.roundExemptMembersByRound,
    this.roundMemoByRound = const {},
    this.roundChargedMembersByRound = const {},
    required this.accountInfo,
    required this.totalSpent,
  });

  final String id;
  final DateTime createdAt;
  final SettlementMode mode;
  final List<Member> people;
  final List<Expense> expenses;
  final List<DrinkOrder> drinkOrders;
  final List<Settlement> settlements;
  final Map<String, double> participationFeeByMember;
  final Map<int, List<String>> roundMembersByRound;
  final Map<int, List<String>> roundExemptMembersByRound;
  final Map<int, String> roundMemoByRound;
  final Map<int, List<String>> roundChargedMembersByRound;
  final AccountInfo accountInfo;
  final double totalSpent;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'mode': mode.name,
      'people': people.map((member) => member.toJson()).toList(),
      'expenses': expenses.map((expense) => expense.toJson()).toList(),
      'drinkOrders': drinkOrders.map((order) => order.toJson()).toList(),
      'settlements': settlements.map((item) => item.toJson()).toList(),
      'participationFeeByMember': participationFeeByMember,
      'roundMembersByRound': roundMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundExemptMembersByRound': roundExemptMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundMemoByRound': roundMemoByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundChargedMembersByRound': roundChargedMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'accountInfo': accountInfo.toJson(),
      'totalSpent': totalSpent,
    };
  }

  factory SettlementHistoryRecord.fromJson(Map<String, dynamic> json) {
    return SettlementHistoryRecord(
      id: json['id']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
      mode: SettlementModeX.fromName(json['mode']?.toString()),
      people:
          (json['people'] as List<dynamic>? ?? const []).map((item) => Member.fromJson(Map<String, dynamic>.from(item as Map))).toList(),
      expenses:
          (json['expenses'] as List<dynamic>? ?? const []).map((item) => Expense.fromJson(Map<String, dynamic>.from(item as Map))).toList(),
      drinkOrders:
          (json['drinkOrders'] as List<dynamic>? ?? const [])
              .map((item) => DrinkOrder.fromJson(Map<String, dynamic>.from(item as Map)))
              .toList(),
      settlements:
          (json['settlements'] as List<dynamic>? ?? const [])
              .map((item) => Settlement.fromJson(Map<String, dynamic>.from(item as Map)))
              .toList(),
      participationFeeByMember:
          (json['participationFeeByMember'] as Map?)?.map((key, value) => MapEntry(key.toString(), (value as num?)?.toDouble() ?? 0)) ??
          const <String, double>{},
      roundMembersByRound: _parseRoundStringListMap(json['roundMembersByRound'] as Map?),
      roundExemptMembersByRound: _parseRoundStringListMap(json['roundExemptMembersByRound'] as Map?),
      roundMemoByRound: _parseRoundStringMap(json['roundMemoByRound'] as Map?),
      roundChargedMembersByRound: _parseRoundStringListMap(json['roundChargedMembersByRound'] as Map?),
      accountInfo: AccountInfo.fromJson(Map<String, dynamic>.from(json['accountInfo'] as Map? ?? const <String, dynamic>{})),
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0,
    );
  }
}

Map<int, List<String>> _parseRoundStringListMap(Map? json) {
  if (json == null) {
    return const <int, List<String>>{};
  }

  return json.map(
    (key, value) =>
        MapEntry(int.tryParse(key.toString()) ?? 1, (value as List<dynamic>? ?? const []).map((item) => item.toString()).toList()),
  );
}

Map<int, String> _parseRoundStringMap(Map? json) {
  if (json == null) {
    return const <int, String>{};
  }

  return json.map((key, value) => MapEntry(int.tryParse(key.toString()) ?? 1, value.toString()));
}
