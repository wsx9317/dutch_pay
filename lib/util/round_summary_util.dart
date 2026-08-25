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
  });

  final int roundNumber;
  final List<String> members;
  final List<String> exemptMembers;
  final double expenseTotal;
  final double drinkTotal;
  final String memo;

  // expenseTotal is the receipt total entered for this round. It already
  // includes alcohol; drinkTotal is only a settlement split, not extra spend.
  double get total => roundCurrency(expenseTotal);
}

List<RoundSummary> buildRoundSummaries({
  required List<Expense> expenses,
  required List<DrinkOrder> drinkOrders,
  Map<int, List<String>> roundMembersByRound = const {},
  Map<int, List<String>> roundExemptMembersByRound = const {},
  Map<int, String> roundMemoByRound = const {},
}) {
  final roundNumbers =
      <int>{
          ...expenses.map((expense) => expense.roundNumber),
          ...drinkOrders.map((order) => order.roundNumber),
          ...roundMembersByRound.keys,
          ...roundExemptMembersByRound.keys,
          ...roundMemoByRound.keys,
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

        return RoundSummary(
          roundNumber: roundNumber,
          members: members,
          exemptMembers: exemptMembers,
          expenseTotal: roundCurrency(roundExpenses.fold<double>(0, (sum, expense) => sum + expense.amount)),
          drinkTotal: roundCurrency(roundDrinkOrders.fold<double>(0, (sum, order) => sum + order.totalPrice)),
          memo: roundMemoByRound[roundNumber] ?? '',
        );
      })
      .toList(growable: false);
}
