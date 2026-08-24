import 'package:flutter/material.dart';

import '../common/app_colors.dart';
import '../common/app_localizations.dart';
import '../model/member.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class BalanceSummaryCard extends StatelessWidget {
  const BalanceSummaryCard({required this.balances, required this.people, required this.isAlcoholMeeting, super.key});

  final Map<String, double> balances;
  final List<Member> people;
  final bool isAlcoholMeeting;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('balancesTitle'),
      child:
          people.isEmpty
              ? Text(l10n.text('addMembersFirst'))
              : Column(
                children:
                    people.map((person) {
                      final balance = balances[person.name] ?? 0;
                      final isPositive = balance >= 0;
                      final statusLabel = isPositive ? l10n.text('getsBackLabel') : l10n.text('owesLabel');
                      final drinkerLabel = person.isDrinker ? l10n.text('memberTypeDrinker') : l10n.text('memberTypeNonDrinker');

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(person.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(isAlcoholMeeting ? '$drinkerLabel · $statusLabel' : statusLabel),
                        trailing: Text(
                          formatCurrency(balance),
                          style: TextStyle(color: isPositive ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w700),
                        ),
                      );
                    }).toList(),
              ),
    );
  }
}
