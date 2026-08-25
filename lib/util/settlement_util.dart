import '../model/admission_policy.dart';
import '../model/drink_order.dart';
import '../model/expense.dart';
import '../model/settlement.dart';
import '../model/settlement_mode.dart';
import 'currency_util.dart';

List<Expense> buildEffectiveExpenses({
  required List<Expense> expenses,
  required List<DrinkOrder> drinkOrders,
  required bool includeDrinkOrders,
  required SettlementMode mode,
  required String organizerName,
}) {
  if (!includeDrinkOrders || mode == SettlementMode.equal) {
    return List<Expense>.from(expenses);
  }

  final effectiveExpenses = <Expense>[];
  final roundNumbers = <int>{...expenses.map((expense) => expense.roundNumber), ...drinkOrders.map((order) => order.roundNumber)};

  for (final round in roundNumbers) {
    final roundExpenses = expenses.where((expense) => expense.roundNumber == round).toList();
    final roundDrinkOrders = drinkOrders.where((order) => order.roundNumber == round).toList();
    var remainingDrinkTotal = roundDrinkOrders.fold<double>(0, (sum, order) => sum + order.totalPrice);

    // The shared-expense amount already includes the alcohol total; remove it before adding the drinker-only split.
    for (final expense in roundExpenses) {
      final sharedAmount = (expense.amount - remainingDrinkTotal).clamp(0, expense.amount).toDouble();
      remainingDrinkTotal = (remainingDrinkTotal - expense.amount).clamp(0, double.infinity).toDouble();
      if (sharedAmount > 0) {
        effectiveExpenses.add(
          Expense(title: expense.title, payer: expense.payer, amount: sharedAmount, participants: expense.participants, roundNumber: round),
        );
      }
    }

    effectiveExpenses.addAll(
      roundDrinkOrders.map(
        (order) => Expense(
          title: order.beverageType,
          payer: organizerName.isEmpty ? order.payer : organizerName,
          amount: order.totalPrice,
          participants: order.participants,
          roundNumber: round,
        ),
      ),
    );
  }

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

// Charges selected members a fixed per-round fee, then splits the remaining round cost among everyone else.
Map<String, double> applyAdmissionPolicyPerRound({
  required List<Expense> expenses,
  required AdmissionPolicy policy,
  required List<String> memberNames,
  required Map<int, List<String>> roundChargedMembersByRound,
  required String organizerName,
}) {
  if (!policy.enabled || policy.feeAmount <= 0) {
    return calculateBalances(expenses, memberNames);
  }

  final validNames = memberNames.toSet();
  final balances = <String, double>{for (final member in memberNames) member: 0};
  final roundNumbers = <int>{...expenses.map((expense) => expense.roundNumber)};

  for (final round in roundNumbers) {
    final roundExpenses = expenses.where((expense) => expense.roundNumber == round).toList();
    final participants = <String>{for (final expense in roundExpenses) ...expense.participants.where(validNames.contains)};

    if (participants.isEmpty) {
      continue;
    }

    final chargedMembers =
        (roundChargedMembersByRound[round] ?? const <String>[])
            .where((member) => participants.contains(member) && member != organizerName)
            .toSet();

    // Keep normal item-by-item N-bbang intact when this round has no fixed-fee participant.
    // This is essential for separate alcohol settlement: shared costs and drink costs have different participant sets.
    if (chargedMembers.isEmpty) {
      final roundBalances = calculateBalances(roundExpenses, memberNames);
      for (final member in memberNames) {
        balances[member] = (balances[member] ?? 0) + (roundBalances[member] ?? 0);
      }
      continue;
    }

    final nonChargedMembers = participants.difference(chargedMembers).toList()..sort();
    final roundTotal = roundExpenses.fold<double>(0, (sum, expense) => sum + expense.amount);
    final feeTotal = policy.feeAmount * chargedMembers.length;
    final remainingTotal = roundTotal - feeTotal;

    // Do not create a negative shared amount when fees exceed the recorded round cost.
    final sharedAmount =
        remainingTotal > 0 && nonChargedMembers.isNotEmpty ? (remainingTotal / nonChargedMembers.length).ceilToDouble() : 0.0;
    final collectedTotal = feeTotal + (sharedAmount * nonChargedMembers.length);
    final roundingExcess = collectedTotal - roundTotal;

    for (final expense in roundExpenses) {
      if (validNames.contains(expense.payer)) {
        balances[expense.payer] = (balances[expense.payer] ?? 0) + expense.amount;
      }
    }

    for (final member in chargedMembers) {
      balances[member] = (balances[member] ?? 0) - policy.feeAmount;
    }
    for (final member in nonChargedMembers) {
      balances[member] = (balances[member] ?? 0) - sharedAmount;
    }

    // Preserve the established rounding policy: excess is credited to the organizer when available.
    final recipient = validNames.contains(organizerName) ? organizerName : roundExpenses.first.payer;
    if (roundingExcess > 0 && validNames.contains(recipient)) {
      balances[recipient] = (balances[recipient] ?? 0) + roundingExcess;
    }
  }

  return balances.map((member, balance) => MapEntry(member, roundCurrency(balance)));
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
