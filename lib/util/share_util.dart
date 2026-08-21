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
    required Map<int, String> roundTitlesByRound,
  }) async {
    final roundSummaries = buildRoundSummaries(
      expenses: expenses,
      drinkOrders: drinkOrders,
      roundMembersByRound: roundMembersByRound,
      roundExemptMembersByRound: roundExemptMembersByRound,
      roundTitlesByRound: roundTitlesByRound,
    );
    final buffer =
        StringBuffer()
          ..writeln(localizations.text('shareHeader'))
          ..writeln()
          ..writeln('[${localizations.text('shareAccountSection')}]')
          ..writeln('${localizations.text('holderNameLabel')}: ${accountInfo.holderName}')
          ..writeln('${localizations.text('bankNameLabel')}: ${accountInfo.bankName}')
          ..writeln('${localizations.text('accountNumberLabel')}: ${accountInfo.accountNumber}')
          ..writeln()
          ..writeln('[${localizations.text('shareRoundsSection')}]');

    if (roundSummaries.isEmpty) {
      buffer.writeln(localizations.text('noCurrentEntries'));
    } else {
      for (final summary in roundSummaries) {
        final roundLabel = localizations.format('roundLabel', {'round': summary.roundNumber.toString()});
        final summaryLabel = summary.title.isEmpty
            ? localizations.format('roundSummaryLabel', {'round': roundLabel, 'amount': formatCurrency(summary.total)})
            : '$roundLabel · ${summary.title} · ${formatCurrency(summary.total)}';
        buffer.writeln('- $summaryLabel');
        buffer.writeln(
          '  ${localizations.format('roundMembersSummaryCompactLabel', {'members': summary.members.isEmpty ? '-' : summary.members.join(', ')})}',
        );
        if (summary.exemptMembers.isNotEmpty) {
          buffer.writeln(
           '  ${localizations.format('roundExemptSummaryCompactLabel', {'members': summary.exemptMembers.join(', ')})}',
          );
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
        buffer.writeln(
          '- ${localizations.format('transferToLabel', {'from': settlement.from, 'to': settlement.to, 'amount': formatCurrency(settlement.amount)})}',
        );
      }
      for (final entry in participationFeeByMember.entries) {
        buffer.writeln(
          '- ${localizations.format('participationPayLabel', {'member': entry.key, 'amount': formatCurrency(entry.value)})}',
        );
      }
    }

    await Share.share(buffer.toString());
  }
}
