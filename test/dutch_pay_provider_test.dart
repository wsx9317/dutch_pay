import 'package:dutch_pay/common/app_localizations.dart';
import 'package:dutch_pay/model/settlement_mode.dart';
import 'package:dutch_pay/provider/dutch_pay_provider.dart';
import 'package:dutch_pay/util/currency_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('DutchPayProvider', () {
    test('resolves device locales for Korean, Japanese, and English fallback', () {
      expect(AppLocalizations.supportedLocales, contains(const Locale('ja')));
      expect(AppLocalizations.resolveLocale(const Locale('ko')).languageCode, 'ko');
      expect(AppLocalizations.resolveLocale(const Locale('ja')).languageCode, 'ja');
      expect(AppLocalizations.resolveLocale(const Locale('zh')).languageCode, 'en');
      expect(formatCurrency(1234567), '₩1,234,567');
    });

    test('starts with an empty draft state', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      expect(provider.people, isEmpty);
      expect(provider.expenses, isEmpty);
      expect(provider.drinkOrders, isEmpty);
      expect(provider.totalSpent, 0);
      expect(provider.currentRoundNumber, 1);
      expect(provider.isAlcoholMeeting, isFalse);
    });

    test('resets the full meeting setup when the current session is destroyed', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.updateAlcoholMeeting(true);
      provider.updateMode(SettlementMode.drinkerAware);
      provider.updateAdmissionEnabled(true);
      provider.updateAdmissionFeeAmount(3000);
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: false);

      final cleared = await provider.clearCurrentSession();

      expect(cleared, isTrue);
      expect(provider.mode, SettlementMode.equal);
      expect(provider.isAlcoholMeeting, isFalse);
      expect(provider.admissionPolicy.enabled, isFalse);
      expect(provider.admissionPolicy.feeAmount, 0);
      expect(provider.people, isEmpty);
      expect(provider.currentRoundNumber, 1);
    });

    test('calculates drinker-aware balances from drink orders', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.updateAlcoholMeeting(true);
      provider.updateMode(SettlementMode.drinkerAware);
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateSelectedDrinkPayer('Alice');

      final added = provider.addDrinkOrder(quantity: 2, unitPrice: 5000);

      expect(added, isTrue);
      expect(provider.balances['Alice'], 5000);
      expect(provider.balances['Bob'], -5000);
      expect(provider.balances['Chris'], 0);
    });

    test('splits all alcohol orders across all drinkers', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.updateAlcoholMeeting(true);
      provider.updateMode(SettlementMode.drinkerAware);
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateSelectedDrinkPayer('Bob');

      final added = provider.addDrinkOrder(quantity: 3, unitPrice: 4000);

      expect(added, isTrue);
      expect(provider.balances['Alice'], -6000);
      expect(provider.balances['Bob'], 6000);
      expect(provider.balances['Chris'], 0);
    });

    test('stores custom drink names for other alcohol orders', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.updateAlcoholMeeting(true);
      provider.updateMode(SettlementMode.drinkerAware);
      provider.addPerson('Alice', isDrinker: true);
      provider.updateSelectedBeverageType('custom');
      provider.updateCustomBeverageName('사케');

      final added = provider.addDrinkOrder(quantity: 1, unitPrice: 12000);

      expect(added, isTrue);
      expect(provider.drinkOrders.single.beverageType, '사케');
    });

    test('splits a shared expense across all members automatically', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateSelectedPayer('Alice');

      final added = provider.addExpense(title: '안주', amount: 30000);

      expect(added, isTrue);
      expect(provider.expenses.single.participants, ['Alice', 'Bob', 'Chris']);
      expect(provider.balances['Alice'], 20000);
      expect(provider.balances['Bob'], -10000);
      expect(provider.balances['Chris'], -10000);
    });

    test('saves the round amount and advances to the next round', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: false);
      provider.addPerson('Bob', isDrinker: false);
      provider.updateSelectedPayer('Alice');
      provider.updateCurrentRoundTitle('1차');

      final saved = provider.saveCurrentRoundExpenseAndMoveToNextRound(30000);

      expect(saved, isTrue);
      expect(provider.expenses.single.title, '1차');
      expect(provider.expenses.single.roundNumber, 1);
      expect(provider.roundTitlesByRound[1], '1차');
      expect(provider.currentRoundNumber, 2);
    });

    test('rounds shared costs up to whole currency units', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: false);
      provider.addPerson('Bob', isDrinker: false);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateSelectedPayer('Alice');

      final added = provider.addExpense(title: '반올림 테스트', amount: 10000);

      expect(added, isTrue);
      expect(provider.balances['Alice'], 6668);
      expect(provider.balances['Bob'], -3334);
      expect(provider.balances['Chris'], -3334);
    });

    test('supports continuing into the next round with different members', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateSelectedPayer('Alice');

      final firstAdded = provider.addExpense(title: '1차 안주', amount: 30000);
      provider.moveToNextRound();
      provider.toggleCurrentRoundMember('Chris');
      provider.updateSelectedPayer('Bob');
      final secondAdded = provider.addExpense(title: '2차 안주', amount: 20000);

      expect(firstAdded, isTrue);
      expect(secondAdded, isTrue);
      expect(provider.expenses[0].roundNumber, 1);
      expect(provider.expenses[1].roundNumber, 2);
      expect(provider.expenses[1].participants, ['Alice', 'Bob']);
      expect(provider.balances['Alice'], 10000);
      expect(provider.balances['Bob'], 0);
      expect(provider.balances['Chris'], -10000);
    });

    test('supports round-specific exemption and charging again in next round', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateSelectedPayer('Alice');
      provider.toggleCurrentRoundExemptMember('Chris');

      final firstAdded = provider.addExpense(title: '1차 면제 안주', amount: 30000);

      provider.moveToNextRound();
      provider.toggleCurrentRoundExemptMember('Chris');
      provider.updateSelectedPayer('Bob');
      final secondAdded = provider.addExpense(title: '2차 안주', amount: 30000);

      expect(firstAdded, isTrue);
      expect(secondAdded, isTrue);
      expect(provider.expenses[0].participants, ['Alice', 'Bob']);
      expect(provider.expenses[1].participants, ['Alice', 'Bob', 'Chris']);
      expect(provider.balances['Alice'], 5000);
      expect(provider.balances['Bob'], 5000);
      expect(provider.balances['Chris'], -10000);
    });

    test('carries exempt members into the next round by default', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.toggleCurrentRoundExemptMember('Chris');

      provider.moveToNextRound();

      expect(provider.currentRoundExemptMembers.map((member) => member.name).toList(), ['Chris']);
    });

    test('excludes exempt drinker from that round drink split', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.updateAlcoholMeeting(true);
      provider.updateMode(SettlementMode.drinkerAware);
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.toggleCurrentRoundExemptMember('Bob');
      provider.updateSelectedDrinkPayer('Alice');

      final added = provider.addDrinkOrder(quantity: 2, unitPrice: 5000);

      expect(added, isTrue);
      expect(provider.drinkOrders.single.participants, ['Alice']);
      expect(provider.balances['Alice'], 0);
      expect(provider.balances['Bob'], 0);
      expect(provider.balances['Chris'], 0);
    });

    test('does not add drink orders when alcohol meeting is disabled', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.updateSelectedDrinkPayer('Alice');

      final added = provider.addDrinkOrder(quantity: 1, unitPrice: 10000);

      expect(added, isFalse);
      expect(provider.drinkOrders, isEmpty);
    });

    test('applies a participation fee to selected members', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.updateAdmissionEnabled(true);
      provider.updateAdmissionFeeAmount(10000);
      provider.toggleChargedMember('Bob');

      expect(provider.balances['Alice'], 0);
      expect(provider.balances['Bob'], 0);
      expect(provider.participationFeeByMember['Bob'], 10000);
      expect(provider.totalSpent, 10000);
    });

    test('includes participation fee inside total settlement amount', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.updateAdmissionEnabled(true);
      provider.updateAdmissionFeeAmount(10000);
      provider.toggleChargedMember('Bob');

      final added = provider.addExpense(title: 'Total bill', amount: 50000);

      expect(added, isTrue);
      expect(provider.totalSpent, 50000);
      expect(provider.balances['Alice'], 10000);
      expect(provider.balances['Bob'], -10000);
      expect(provider.participationFeeByMember, isEmpty);
      expect(provider.settlements, hasLength(1));
      expect(provider.settlements.single.from, 'Bob');
      expect(provider.settlements.single.to, 'Alice');
      expect(provider.settlements.single.amount, 10000);
    });

    test('applies participation fee only to selected members', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateAdmissionEnabled(true);
      provider.updateAdmissionFeeAmount(5000);
      provider.toggleChargedMember('Chris');

      expect(provider.balances['Alice'], 0);
      expect(provider.balances['Bob'], 0);
      expect(provider.balances['Chris'], 0);
      expect(provider.participationFeeByMember['Chris'], 5000);
      expect(provider.totalSpent, 5000);
    });

    test('excludes the organizer from the participation fee list', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.updateAdmissionEnabled(true);
      provider.updateAdmissionFeeAmount(4000);
      provider.toggleChargedMember('Alice');
      provider.toggleChargedMember('Bob');
      provider.updateOrganizerName('Alice');

      expect(provider.admissionApplicableMembers, ['Bob']);
      expect(provider.participationFeeByMember.containsKey('Alice'), isFalse);
      expect(provider.participationFeeByMember['Bob'], 4000);
      expect(provider.totalSpent, 4000);
    });

    test('excludes the account holder from the participation fee list', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.addPerson('Chris', isDrinker: false);
      provider.updateAdmissionEnabled(true);
      provider.updateAdmissionFeeAmount(5000);
      provider.toggleChargedMember('Bob');
      provider.toggleChargedMember('Chris');
      provider.updateAccountInfo(holderName: 'Bob');

      expect(provider.admissionApplicableMembers, ['Chris']);
      expect(provider.participationFeeByMember.containsKey('Bob'), isFalse);
      expect(provider.participationFeeByMember['Chris'], 5000);
      expect(provider.totalSpent, 5000);
    });

    test('saves participation fee obligations to history', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: false);
      provider.updateAdmissionEnabled(true);
      provider.updateAdmissionFeeAmount(3000);
      provider.toggleChargedMember('Bob');

      final saved = await provider.completeSettlementAndReset();

      expect(saved, isTrue);
      expect(provider.history, hasLength(1));
      expect(provider.history.single.participationFeeByMember['Bob'], 3000);
    });

    test('saves history and clears the current draft', () async {
      final provider = DutchPayProvider();
      await provider.ready;

      await provider.clearCurrentSession();
      provider.addPerson('Alice', isDrinker: true);
      provider.addPerson('Bob', isDrinker: true);
      provider.updateSelectedPayer('Alice');

      final added = provider.addExpense(title: '안주', amount: 20000);
      final saved = await provider.completeSettlementAndReset();

      expect(added, isTrue);
      expect(saved, isTrue);
      expect(provider.history, hasLength(1));
      expect(provider.people, isEmpty);
      expect(provider.expenses, isEmpty);

      final restored = DutchPayProvider();
      await restored.ready;

      expect(restored.history, hasLength(1));
      expect(restored.people, isEmpty);
    });
  });
}
