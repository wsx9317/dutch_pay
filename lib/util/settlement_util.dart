import '../model/admission_policy.dart';
import '../model/drink_order.dart';
import '../model/expense.dart';
import '../model/settlement.dart';
import 'currency_util.dart';

List<Expense> buildEffectiveExpenses({
  required List<Expense> expenses,
  required List<DrinkOrder> drinkOrders,
  required bool includeDrinkOrders,
}) {
  final effectiveExpenses = <Expense>[...expenses];

  if (!includeDrinkOrders) {
    return effectiveExpenses;
  }

  // A round's entered total already includes alcohol.  Alcohol is therefore
  // carved out of the round total before it is split among all attendees.
  final alcoholByRound = <int, double>{};
  for (final order in drinkOrders) {
    alcoholByRound[order.roundNumber] = (alcoholByRound[order.roundNumber] ?? 0) + order.totalPrice;
  }
  for (final entry in alcoholByRound.entries) {
    final index = effectiveExpenses.indexWhere((expense) => expense.roundNumber == entry.key);
    if (index >= 0) {
      final total = effectiveExpenses[index];
      effectiveExpenses[index] = Expense(
        title: total.title,
        payer: total.payer,
        amount: (total.amount - entry.value).clamp(0, double.infinity).toDouble(),
        participants: total.participants,
        roundNumber: total.roundNumber,
      );
    }
  }

  effectiveExpenses.addAll(
    drinkOrders.map(
      (order) => Expense(
        title: order.beverageType,
        payer: order.payer,
        amount: order.totalPrice,
        participants: order.participants,
        roundNumber: order.roundNumber,
      ),
    ),
  );

  return effectiveExpenses;
}

Map<String, double> calculateBalances(List<Expense> expenses, List<String> people) {
  final credits = calculateCredits(expenses, people);
  final debts = calculateDebts(expenses, people);
  final balances = <String, double>{for (final person in people) person: 0};

  for (final person in people) {
    balances[person] = (credits[person] ?? 0) - (debts[person] ?? 0);
  }

  return balances.map((key, value) => MapEntry(key, roundCurrency(value)));
}

Map<String, double> calculateCredits(List<Expense> expenses, List<String> people) {
  final credits = <String, double>{for (final person in people) person: 0};
  final validPeople = credits.keys.toSet();

  for (final expense in expenses) {
    if (!credits.containsKey(expense.payer)) {
      continue;
    }

    // Splits round up per person, so the payer is credited the rounding excess.
    final split = _splitExpense(expense, validPeople);
    credits[expense.payer] = (credits[expense.payer] ?? 0) + expense.amount + (split?.excess ?? 0);
  }

  return credits.map((key, value) => MapEntry(key, roundCurrency(value)));
}

Map<String, double> calculateDebts(List<Expense> expenses, List<String> people) {
  final debts = <String, double>{for (final person in people) person: 0};
  final validPeople = debts.keys.toSet();

  for (final expense in expenses) {
    final split = _splitExpense(expense, validPeople);
    if (split == null) {
      continue;
    }

    for (final participant in expense.participants.where(validPeople.contains)) {
      debts[participant] = (debts[participant] ?? 0) + split.ceiledShare;
    }
  }

  return debts.map((key, value) => MapEntry(key, roundCurrency(value)));
}

// Rounds each participant's share up to the next whole won so the organizer keeps the excess.
_ExpenseSplit? _splitExpense(Expense expense, Set<String> validPeople) {
  final participantCount = expense.participants.where(validPeople.contains).length;
  if (participantCount == 0) {
    return null;
  }

  final ceiledShare = (expense.amount / participantCount).ceilToDouble();
  final excess = ceiledShare * participantCount - expense.amount;
  return _ExpenseSplit(ceiledShare, excess);
}

class _ExpenseSplit {
  const _ExpenseSplit(this.ceiledShare, this.excess);

  final double ceiledShare;
  final double excess;
}

// Charges the admission fee to each round's chosen payers, crediting it directly to the organizer.
Map<String, double> applyAdmissionPolicyPerRound({
  required List<Expense> expenses,
  required AdmissionPolicy policy,
  required List<String> memberNames,
  required Map<int, List<String>> roundChargedMembersByRound,
  required String organizerName,
}) {
  // A person marked as fee-only must never remain in a round's 1/N split,
  // including old entries created before that option was selected.
  final feeOnlyAdjustedExpenses = expenses
      .map(
        (expense) => Expense(
          title: expense.title,
          payer: expense.payer,
          amount: expense.amount,
          participants: expense.participants
              .where((member) => !(roundChargedMembersByRound[expense.roundNumber] ?? const <String>[]).contains(member))
              .toList(),
          roundNumber: expense.roundNumber,
        ),
      )
      .where((expense) => expense.participants.isNotEmpty)
      .toList();
  final balances = calculateBalances(feeOnlyAdjustedExpenses, memberNames);

  if (!policy.enabled || policy.feeAmount <= 0 || !memberNames.contains(organizerName)) {
    return balances;
  }

  final validNames = memberNames.toSet();
  var organizerCredit = 0.0;

  for (final chargedMembers in roundChargedMembersByRound.values) {
    for (final member in chargedMembers.where(validNames.contains)) {
      if (member == organizerName) {
        continue;
      }

      balances[member] = roundCurrency((balances[member] ?? 0) - policy.feeAmount);
      organizerCredit += policy.feeAmount;
    }
  }

  balances[organizerName] = roundCurrency((balances[organizerName] ?? 0) + organizerCredit);

  return balances;
}

List<Settlement> generateSettlements(Map<String, double> balances) {
  final creditors =
      balances.entries.where((entry) => entry.value > 0.01).map((entry) => _BalanceNode(entry.key, entry.value)).toList()..sort(_sortNodes);

  final debtors =
      balances.entries.where((entry) => entry.value < -0.01).map((entry) => _BalanceNode(entry.key, entry.value.abs())).toList()
        ..sort(_sortNodes);

  final settlements = <Settlement>[];
  var creditorIndex = 0;
  var debtorIndex = 0;

  while (creditorIndex < creditors.length && debtorIndex < debtors.length) {
    final creditor = creditors[creditorIndex];
    final debtor = debtors[debtorIndex];
    final transferAmount = creditor.amount < debtor.amount ? creditor.amount : debtor.amount;

    settlements.add(Settlement(from: debtor.name, to: creditor.name, amount: roundCurrency(transferAmount)));

    creditor.amount = roundCurrency(creditor.amount - transferAmount);
    debtor.amount = roundCurrency(debtor.amount - transferAmount);

    if (creditor.amount <= 0.01) {
      creditorIndex++;
    }

    if (debtor.amount <= 0.01) {
      debtorIndex++;
    }
  }

  return settlements;
}

// Everyone settles directly with the organizer instead of matching arbitrary creditor/debtor pairs.
List<Settlement> generateOrganizerSettlements(Map<String, double> balances, String organizerName) {
  if (!balances.containsKey(organizerName)) {
    return generateSettlements(balances);
  }

  final settlements = <Settlement>[];
  final memberNames = balances.keys.toList()..sort();

  for (final member in memberNames) {
    if (member == organizerName) {
      continue;
    }

    final amount = roundCurrency(balances[member] ?? 0);
    if (amount > 0.01) {
      settlements.add(Settlement(from: organizerName, to: member, amount: amount));
    } else if (amount < -0.01) {
      settlements.add(Settlement(from: member, to: organizerName, amount: -amount));
    }
  }

  return settlements;
}

int _sortNodes(_BalanceNode left, _BalanceNode right) {
  final byAmount = right.amount.compareTo(left.amount);
  if (byAmount != 0) {
    return byAmount;
  }

  return left.name.compareTo(right.name);
}

class _BalanceNode {
  _BalanceNode(this.name, this.amount);

  final String name;
  double amount;
}
