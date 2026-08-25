import '../model/drink_order.dart';
import '../model/expense.dart';
import 'currency_util.dart';

class RoundSummary {
  const RoundSummary({
    required this.roundNumber,
    required this.members,
    required this.exemptMembers,
    required this.expenseTotal,
    required this.drinkTotal,
    this.memo = '',
    this.chargedMembers = const [],
  });

  final int roundNumber;
  final List<String> members;
  final List<String> exemptMembers;
  final double expenseTotal;
  final double drinkTotal;
  final String memo;
  final List<String> chargedMembers;

  // Shared expense is the round total; drinkTotal is a tracked portion of it, not an added amount.
  double get total => expenseTotal;
}

List<RoundSummary> buildRoundSummaries({
  required List<Expense> expenses,
  required List<DrinkOrder> drinkOrders,
  Map<int, List<String>> roundMembersByRound = const {},
  Map<int, List<String>> roundExemptMembersByRound = const {},
  Map<int, String> roundMemoByRound = const {},
  Map<int, List<String>> roundChargedMembersByRound = const {},
}) {
  final roundNumbers =
      <int>{
          ...expenses.map((expense) => expense.roundNumber),
          ...drinkOrders.map((order) => order.roundNumber),
          ...roundMembersByRound.keys,
          ...roundExemptMembersByRound.keys,
          ...roundMemoByRound.keys,
          ...roundChargedMembersByRound.keys,
        }.toList()
        ..sort();

  return roundNumbers
      .map((roundNumber) {
        final roundExpenses = expenses.where((expense) => expense.roundNumber == roundNumber);
        final roundDrinkOrders = drinkOrders.where((order) => order.roundNumber == roundNumber);
        final inferredMembers =
            <String>{
                for (final expense in roundExpenses) ...expense.participants,
                for (final order in roundDrinkOrders) ...order.participants,
              }.toList()
              ..sort();
        final members = (roundMembersByRound[roundNumber] ?? inferredMembers).toList()..sort();
        final exemptMembers = (roundExemptMembersByRound[roundNumber] ?? const <String>[]).toList()..sort();
        final chargedMembers = (roundChargedMembersByRound[roundNumber] ?? const <String>[]).toList()..sort();

        return RoundSummary(
          roundNumber: roundNumber,
          members: members,
          exemptMembers: exemptMembers,
          expenseTotal: roundCurrency(roundExpenses.fold<double>(0, (sum, expense) => sum + expense.amount)),
          drinkTotal: roundCurrency(roundDrinkOrders.fold<double>(0, (sum, order) => sum + order.totalPrice)),
          memo: roundMemoByRound[roundNumber] ?? '',
          chargedMembers: chargedMembers,
        );
      })
      .toList(growable: false);
}
