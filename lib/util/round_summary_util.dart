import '../model/drink_order.dart';
import '../model/expense.dart';
import 'currency_util.dart';

class RoundSummary {
  const RoundSummary({
    required this.roundNumber,
    required this.title,
    required this.members,
    required this.exemptMembers,
    required this.expenseTotal,
    required this.drinkTotal,
  });

  final int roundNumber;
  final String title;
  final List<String> members;
  final List<String> exemptMembers;
  final double expenseTotal;
  final double drinkTotal;

  double get total => roundCurrency(expenseTotal + drinkTotal);
}

List<RoundSummary> buildRoundSummaries({
  required List<Expense> expenses,
  required List<DrinkOrder> drinkOrders,
  Map<int, List<String>> roundMembersByRound = const {},
  Map<int, List<String>> roundExemptMembersByRound = const {},
  Map<int, String> roundTitlesByRound = const {},
}) {
  final roundNumbers =
      <int>{
          ...expenses.map((expense) => expense.roundNumber),
          ...drinkOrders.map((order) => order.roundNumber),
          ...roundMembersByRound.keys,
          ...roundExemptMembersByRound.keys,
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
        final title = roundTitlesByRound[roundNumber]?.trim() ?? '';

        return RoundSummary(
          roundNumber: roundNumber,
          title: title,
          members: members,
          exemptMembers: exemptMembers,
          expenseTotal: roundCurrency(roundExpenses.fold<double>(0, (sum, expense) => sum + expense.amount)),
          drinkTotal: roundCurrency(roundDrinkOrders.fold<double>(0, (sum, order) => sum + order.totalPrice)),
        );
      })
      .toList(growable: false);
}
