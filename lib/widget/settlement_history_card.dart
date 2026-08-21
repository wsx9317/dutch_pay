import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/settlement_history_record.dart';
import '../model/settlement_mode.dart';
import '../util/currency_util.dart';
import '../util/date_time_util.dart';
import '../util/round_summary_util.dart';
import 'section_card.dart';

class SettlementHistoryCard extends StatelessWidget {
  const SettlementHistoryCard({required this.history, super.key});

  final List<SettlementHistoryRecord> history;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('historyTitle'),
      child:
          history.isEmpty
              ? Text(l10n.text('emptyHistory'))
              : Column(
                children:
                    history.map((record) {
                      final modeText = record.mode == SettlementMode.equal ? l10n.text('modeEqualTitle') : l10n.text('modeDrinkerTitle');
                      final roundSummaries = buildRoundSummaries(
                        expenses: record.expenses,
                        drinkOrders: record.drinkOrders,
                        roundMembersByRound: record.roundMembersByRound,
                        roundExemptMembersByRound: record.roundExemptMembersByRound,
                        roundTitlesByRound: record.roundTitlesByRound,
                      );

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.03), borderRadius: BorderRadius.circular(18)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(formatDateTime(record.createdAt), style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text('$modeText · ${formatCurrency(record.totalSpent)}'),
                            const SizedBox(height: 6),
                            Text(record.people.map((member) => member.name).join(', ')),
                            if (roundSummaries.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                l10n.text('historyRoundSectionTitle'),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              ...roundSummaries.map(
                                (summary) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        summary.title.isEmpty
                                            ? l10n.format('roundSummaryLabel', {
                                                'round': l10n.format('roundLabel', {
                                                  'round': summary.roundNumber.toString(),
                                                }),
                                                'amount': formatCurrency(summary.total),
                                              })
                                            : '${l10n.format('roundLabel', {'round': summary.roundNumber.toString()})} · ${summary.title} · ${formatCurrency(summary.total)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.format(
                                          'roundMembersSummaryCompactLabel',
                                          {
                                            'members': summary.members.isEmpty
                                                ? '-'
                                                : summary.members.join(', '),
                                          },
                                        ),
                                      ),
                                      Text(
                                        l10n.format('roundExpenseAmountLabel', {
                                          'amount': formatCurrency(
                                            summary.expenseTotal,
                                          ),
                                        }),
                                      ),
                                      Text(
                                        l10n.format('roundDrinkAmountLabel', {
                                          'amount': formatCurrency(
                                            summary.drinkTotal,
                                          ),
                                        }),
                                      ),
                                      if (summary.exemptMembers.isNotEmpty)
                                        Text(
                                          l10n.format(
                                            'roundExemptSummaryCompactLabel',
                                            {
                                              'members': summary.exemptMembers
                                                  .join(', '),
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            if (record.settlements.isEmpty &&
                                record.participationFeeByMember.isEmpty)
                              Text(l10n.text('allSettled'))
                            else ...[
                              ...record.settlements.map(
                                (settlement) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    l10n.format('transferToLabel', {
                                      'from': settlement.from,
                                      'to': settlement.to,
                                      'amount': formatCurrency(settlement.amount),
                                    }),
                                  ),
                                ),
                              ),
                              ...record.participationFeeByMember.entries.map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    l10n.format('participationPayLabel', {
                                      'member': entry.key,
                                      'amount': formatCurrency(entry.value),
                                    }),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
              ),
    );
  }
}
