import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/admission_policy.dart';
import '../model/drink_order.dart';
import '../model/expense.dart';
import '../util/beverage_util.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class CurrentEntriesCard extends StatelessWidget {
  const CurrentEntriesCard({
    required this.expenses,
    required this.drinkOrders,
    required this.includeDrinkOrders,
    required this.admissionPolicy,
    required this.memberNames,
    this.excludedParticipationMembers = const [],
    super.key,
  });

  final List<Expense> expenses;
  final List<DrinkOrder> drinkOrders;
  final bool includeDrinkOrders;
  final AdmissionPolicy admissionPolicy;
  final List<String> memberNames;
  final List<String> excludedParticipationMembers;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasDrinkOrders = includeDrinkOrders && drinkOrders.isNotEmpty;
    final hasAdmissionEntry = admissionPolicy.enabled && admissionPolicy.feeAmount > 0;
    final participationMembers = admissionPolicy.applicableMembers(memberNames, additionalExcludedMembers: excludedParticipationMembers);

    return SectionCard(
      title: l10n.text('currentEntriesTitle'),
      child:
          expenses.isEmpty && !hasDrinkOrders && !hasAdmissionEntry
              ? Text(l10n.text('noCurrentEntries'))
              : Column(
                children: [
                  ...expenses.map(
                    (expense) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.receipt_long_rounded),
                      title: Text(expense.title),
                      subtitle: Text(
                        '${l10n.format('roundLabel', {'round': expense.roundNumber.toString()})} · ${expense.payer} · ${l10n.format('splitWithAllMembersLabel', {'count': expense.participants.length.toString()})}',
                      ),
                      trailing: Text(formatCurrency(expense.amount)),
                    ),
                  ),
                  if (hasDrinkOrders)
                    ...drinkOrders.map(
                      (order) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.liquor_rounded),
                        title: Text(beverageTypeLabel(l10n, order.beverageType)),
                        subtitle: Text(
                          '${l10n.format('roundLabel', {'round': order.roundNumber.toString()})} · ${order.payer} · ${order.quantity}${l10n.text('countUnit')} · ${order.participants.length}${l10n.text('drinkersCountLabel')}',
                        ),
                        trailing: Text(formatCurrency(order.totalPrice)),
                      ),
                    ),
                  if (hasAdmissionEntry)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.confirmation_number_outlined),
                      title: Text(l10n.text('participationFeeEntryTitle')),
                      subtitle: Text(participationMembers.join(', ')),
                      trailing: Text(
                        formatCurrency(admissionPolicy.totalCost(memberNames, additionalExcludedMembers: excludedParticipationMembers)),
                      ),
                    ),
                ],
              ),
    );
  }
}
