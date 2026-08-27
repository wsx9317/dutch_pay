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
    required Map<String, double> balances,
    required String organizerName,
  }) async {
    final roundSummaries = buildRoundSummaries(
      expenses: expenses,
      drinkOrders: drinkOrders,
      roundMembersByRound: roundMembersByRound,
      roundExemptMembersByRound: roundExemptMembersByRound,
    );
    final buffer =
        StringBuffer()
          ..writeln('모임 정산 안내')
          ..writeln()
          ..writeln('[입금 계좌]')
          ..writeln(accountInfo.holderName)
          ..writeln('${accountInfo.bankName} ${accountInfo.accountNumber}')
          ..writeln()
          ..writeln('[차수별 내역]');

    final shareRounds = roundSummaries.where((summary) {
      final feePayers = roundChargedMembersByRound[summary.roundNumber] ?? const <String>[];
      return summary.total > 0 || feePayers.isNotEmpty;
    }).toList();
    if (shareRounds.isEmpty) {
      buffer.writeln(localizations.text('noCurrentEntries'));
    } else {
      for (final summary in shareRounds) {
        buffer.writeln('- ${summary.roundNumber}차 · 총 ${formatCurrency(summary.total)}');
        buffer.writeln('  참석: ${summary.members.isEmpty ? '-' : summary.members.join(', ')}');
        final feePayers = roundChargedMembersByRound[summary.roundNumber] ?? const <String>[];
        if (feePayers.isNotEmpty) {
          buffer.writeln(
           '  참가비: ${feePayers.join(', ')}',
          );
        }
      }
    }

    buffer
      ..writeln()
          ..writeln('[정산 내용]');

    final payers = balances.entries
        .where((entry) => entry.key != organizerName && entry.value < -0.01)
        .toList()
      ..sort((left, right) => left.key.compareTo(right.key));
    if (payers.isEmpty) {
      buffer.writeln(localizations.text('shareEmptySettlement'));
    } else {
      for (final payer in payers) {
        buffer.writeln('- ${payer.key} : ${formatCurrency(-payer.value)}');
      }
    }

    await Share.share(buffer.toString());
  }
}
