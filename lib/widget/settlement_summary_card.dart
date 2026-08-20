import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/settlement.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class SettlementSummaryCard extends StatelessWidget {
  const SettlementSummaryCard({
    required this.settlements,
    required this.participationFeeByMember,
    super.key,
  });

  final List<Settlement> settlements;
  final Map<String, double> participationFeeByMember;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('settlementsTitle'),
      child: settlements.isEmpty && participationFeeByMember.isEmpty
          ? Text(l10n.text('allSettled'))
          : Column(
              children: [
                ...settlements.map((settlement) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.arrow_upward_rounded),
                    ),
                    title: Text(
                      l10n.format('transferToLabel', {
                        'from': settlement.from,
                        'to': settlement.to,
                        'amount': formatCurrency(settlement.amount),
                      }),
                    ),
                  );
                }),
                ...participationFeeByMember.entries.map((entry) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.confirmation_number_outlined),
                    ),
                    title: Text(
                      l10n.format('participationPayLabel', {
                        'member': entry.key,
                        'amount': formatCurrency(entry.value),
                      }),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
