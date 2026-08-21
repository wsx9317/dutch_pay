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

  for (final expense in expenses) {
    if (!credits.containsKey(expense.payer)) {
      continue;
    }

    final participants = expense.participants.where(credits.containsKey).toList()..sort();
    if (participants.isEmpty) {
      continue;
    }

    final roundedShare = (expense.amount / participants.length).ceilToDouble();
    credits[expense.payer] = (credits[expense.payer] ?? 0) + (roundedShare * participants.length);
  }

  return credits.map((key, value) => MapEntry(key, roundCurrency(value)));
}

Map<String, double> calculateDebts(List<Expense> expenses, List<String> people) {
  final debts = <String, double>{for (final person in people) person: 0};

  for (final expense in expenses) {
    final participants = expense.participants.where(debts.containsKey).toList()..sort();

    if (participants.isEmpty) {
      continue;
    }

    final share = (expense.amount / participants.length).ceilToDouble();
    for (final participant in participants) {
      debts[participant] = (debts[participant] ?? 0) + share;
    }
  }

  return debts.map((key, value) => MapEntry(key, roundCurrency(value)));
}

Map<String, double> applyAdmissionPolicy({
  required List<Expense> expenses,
  required AdmissionPolicy policy,
  required List<String> memberNames,
  Iterable<String> additionalExcludedMembers = const [],
}) {
  final baseBalances = calculateBalances(expenses, memberNames);
  final applicableMembers = policy.applicableMembers(memberNames, additionalExcludedMembers: additionalExcludedMembers);
  final totalExpenseAmount = roundCurrency(expenses.fold<double>(0, (sum, expense) => sum + expense.amount));

  if (!policy.enabled || policy.feeAmount <= 0 || applicableMembers.isEmpty || totalExpenseAmount <= 0) {
    return baseBalances;
  }

  final rawCredits = calculateCredits(expenses, memberNames);
  final rawDebts = calculateDebts(expenses, memberNames);
  final chargedMembers = applicableMembers.toSet();
  final nonChargedMembers = memberNames.where((member) => !chargedMembers.contains(member)).toList();
  final admissionTotal = roundCurrency(policy.feeAmount * chargedMembers.length);
  final rawNonChargedTotal = roundCurrency(nonChargedMembers.fold<double>(0, (sum, member) => sum + (rawDebts[member] ?? 0)));

  if (admissionTotal > totalExpenseAmount || rawNonChargedTotal <= 0) {
    return baseBalances;
  }

  final remainingTotal = roundCurrency(totalExpenseAmount - admissionTotal);
  final scaleFactor = remainingTotal / rawNonChargedTotal;
  final adjustedBalances = <String, double>{for (final member in memberNames) member: 0};

  for (final member in memberNames) {
    final adjustedDebt = chargedMembers.contains(member) ? policy.feeAmount : (rawDebts[member] ?? 0) * scaleFactor;
    adjustedBalances[member] = roundCurrency((rawCredits[member] ?? 0) - adjustedDebt);
  }

  return adjustedBalances;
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
