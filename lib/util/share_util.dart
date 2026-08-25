import 'package:share_plus/share_plus.dart';

import '../common/app_localizations.dart';
import '../model/account_info.dart';
import '../model/drink_order.dart';
import '../model/expense.dart';
import '../model/settlement.dart';
import 'currency_util.dart';
import 'round_summary_util.dart';

abstract final class ShareUtil {
  static Future<void> shareSettlementSummary({
    required AppLocalizations localizations,
    required AccountInfo accountInfo,
    required List<Expense> expenses,
    required List<DrinkOrder> drinkOrders,
    required List<Settlement> settlements,
    required Map<String, double> participationFeeByMember,
    required Map<int, List<String>> roundMembersByRound,
    required Map<int, List<String>> roundExemptMembersByRound,
    required Map<int, List<String>> roundChargedMembersByRound,
  }) async {
    final roundSummaries = buildRoundSummaries(
      expenses: expenses,
      drinkOrders: drinkOrders,
      roundMembersByRound: roundMembersByRound,
      roundExemptMembersByRound: roundExemptMembersByRound,
      roundChargedMembersByRound: roundChargedMembersByRound,
    ).where((summary) => summary.total > 0).toList(growable: false);
    final buffer =
        StringBuffer()
          ..writeln(localizations.text('shareHeader'))
          ..writeln()
          ..writeln('[${localizations.text('shareAccountSection')}]')
          ..writeln(accountInfo.holderName)
          ..writeln('${accountInfo.bankName} ${accountInfo.accountNumber}')
          ..writeln()
          ..writeln('[${localizations.text('shareRoundsSection')}]');

    if (roundSummaries.isEmpty) {
      buffer.writeln(localizations.text('noCurrentEntries'));
    } else {
      for (final summary in roundSummaries) {
        buffer.writeln(
          '- ${localizations.format('roundSummaryLabel', {
            'round': localizations.format('roundLabel', {'round': summary.roundNumber.toString()}),
            'amount': formatCurrency(summary.total),
          })}',
        );
        buffer.writeln(
          '  ${localizations.format('roundMembersSummaryCompactLabel', {'members': summary.members.isEmpty ? '-' : summary.members.join(', ')})}',
        );
        if (summary.exemptMembers.isNotEmpty) {
          buffer.writeln('  ${localizations.format('roundExemptSummaryCompactLabel', {'members': summary.exemptMembers.join(', ')})}');
        }
        if (summary.chargedMembers.isNotEmpty) {
          buffer.writeln('  ${localizations.format('roundParticipationFeeSummaryLabel', {'members': summary.chargedMembers.join(', ')})}');
        }
      }
    }

    buffer
      ..writeln()
      ..writeln('[${localizations.text('shareSettlementSection')}]');

    if (settlements.isEmpty && participationFeeByMember.isEmpty) {
      buffer.writeln(localizations.text('shareEmptySettlement'));
    } else {
      for (final settlement in settlements) {
        buffer.writeln('- ${settlement.from} : ${formatCurrency(settlement.amount)}');
      }
      for (final entry in participationFeeByMember.entries) {
        buffer.writeln('- ${entry.key} : ${formatCurrency(entry.value)}');
      }
    }

    await Share.share(buffer.toString());
  }
}
