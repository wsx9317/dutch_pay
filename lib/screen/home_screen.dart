import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/app_colors.dart';
import '../common/app_localizations.dart';
import '../model/settlement_mode.dart';
import '../provider/dutch_pay_provider.dart';
import '../util/beverage_util.dart';
import '../util/share_util.dart';
import '../widget/account_share_card.dart';
import '../widget/balance_summary_card.dart';
import '../widget/current_entries_card.dart';
import '../widget/drink_order_form_card.dart';
import '../widget/expense_form_card.dart';
import '../widget/people_section_card.dart';
import '../widget/participation_rule_card.dart';
import '../widget/round_section_card.dart';
import '../widget/session_action_card.dart';
import '../widget/settings_card.dart';
import '../widget/settlement_history_card.dart';
import '../widget/settlement_summary_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const String routeName = '/';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final TextEditingController _personController;
  late final TextEditingController _expenseTitleController;
  late final TextEditingController _amountController;
  late final TextEditingController _drinkCountController;
  late final TextEditingController _drinkPriceController;
  late final TextEditingController _customBeverageController;
  late final TextEditingController _participationFeeController;
  late final TextEditingController _holderController;
  late final TextEditingController _bankController;
  late final TextEditingController _accountController;
  bool _newMemberIsDrinker = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _personController = TextEditingController();
    _expenseTitleController = TextEditingController();
    _amountController = TextEditingController();
    _drinkCountController = TextEditingController();
    _drinkPriceController = TextEditingController();
    _customBeverageController = TextEditingController();
    _participationFeeController = TextEditingController();
    _holderController = TextEditingController();
    _bankController = TextEditingController();
    _accountController = TextEditingController();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _personController.dispose();
    _expenseTitleController.dispose();
    _amountController.dispose();
    _drinkCountController.dispose();
    _drinkPriceController.dispose();
    _customBeverageController.dispose();
    _participationFeeController.dispose();
    _holderController.dispose();
    _bankController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) {
      return;
    }

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        unawaited(context.read<DutchPayProvider>().persistNow());
        break;
      case AppLifecycleState.resumed:
        break;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _syncController(TextEditingController controller, String value) {
    if (controller.text == value) {
      return;
    }

    controller.value = controller.value.copyWith(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
      composing: TextRange.empty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.text('homeTitle')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton(onPressed: context.read<DutchPayProvider>().toggleLocale, child: Text(l10n.text('localeButton'))),
          ),
        ],
      ),
      body: SafeArea(
        child: Consumer<DutchPayProvider>(
          builder: (context, provider, _) {
            if (!provider.isReady) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [const CircularProgressIndicator(), const SizedBox(height: 12), Text(l10n.text('loadingLabel'))],
                ),
              );
            }

            _syncController(_holderController, provider.accountInfo.holderName);
            _syncController(_bankController, provider.accountInfo.bankName);
            _syncController(_accountController, provider.accountInfo.accountNumber);
            _syncController(
              _participationFeeController,
              provider.admissionPolicy.feeAmount <= 0
                  ? ''
                  : provider.admissionPolicy.feeAmount.toStringAsFixed(0),
            );
            if (isCustomBeverageType(provider.selectedBeverageType)) {
              _syncController(_customBeverageController, provider.customBeverageName);
            } else if (_customBeverageController.text.isNotEmpty) {
              _customBeverageController.clear();
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF8B6CFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.text('newSettlementTitle'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(l10n.text('newSettlementDescription'), style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          _MetricTile(label: l10n.text('memberCountLabel'), value: provider.people.length.toString()),
                          const SizedBox(width: 12),
                          _MetricTile(label: l10n.text('expenseCountLabel'), value: provider.activeEntryCount.toString()),
                          const SizedBox(width: 12),
                          _MetricTile(label: l10n.text('totalSpentLabel'), value: provider.totalSpent.toStringAsFixed(0)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(l10n.text('inputSectionTitle'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                SettingsCard(
                  isAlcoholMeeting: provider.isAlcoholMeeting,
                  mode: provider.mode,
                  onAlcoholMeetingChanged: provider.updateAlcoholMeeting,
                  onModeChanged: provider.updateMode,
                ),
                const SizedBox(height: 16),
                ParticipationRuleCard(
                  feeController: _participationFeeController,
                  policy: provider.admissionPolicy,
                  people: provider.people,
                  onEnabledChanged: provider.updateAdmissionEnabled,
                  onFeeChanged: (value) {
                    provider.updateAdmissionFeeAmount(
                      double.tryParse(value.trim()) ?? 0,
                    );
                  },
                  onToggleChargedMember: provider.toggleChargedMember,
                ),
                const SizedBox(height: 16),
                PeopleSectionCard(
                  controller: _personController,
                  people: provider.people,
                  isAlcoholMeeting: provider.isAlcoholMeeting,
                  isNewMemberDrinker: _newMemberIsDrinker,
                  onNewMemberDrinkerChanged: (value) {
                    setState(() => _newMemberIsDrinker = value);
                  },
                  onAddPerson: () {
                    final added = provider.addPerson(
                      _personController.text,
                      isDrinker: provider.isAlcoholMeeting
                          ? _newMemberIsDrinker
                          : false,
                    );
                    if (!added) {
                      final message = _personController.text.trim().isEmpty ? l10n.text('emptyPerson') : l10n.text('duplicatePerson');
                      _showMessage(message);
                      return;
                    }

                    _personController.clear();
                  },
                  onToggleMemberDrinker: provider.toggleMemberDrinker,
                ),
                const SizedBox(height: 16),
                RoundSectionCard(
                  roundNumber: provider.currentRoundNumber,
                  people: provider.people,
                  selectedMembers: provider.currentRoundMembers,
                  exemptMembers: provider.currentRoundExemptMembers,
                  onToggleMember: (name) {
                    final changed = provider.toggleCurrentRoundMember(name);
                    if (!changed) {
                      _showMessage(l10n.text('selectAtLeastOneRoundMember'));
                    }
                  },
                  onToggleExemptMember: (name) {
                    final changed = provider.toggleCurrentRoundExemptMember(name);
                    if (!changed) {
                      _showMessage(l10n.text('selectAtLeastOnePayingRoundMember'));
                    }
                  },
                  onNextRound: () {
                    provider.moveToNextRound();
                    _showMessage(
                      l10n.format('movedToNextRoundMessage', {
                        'round': provider.currentRoundNumber.toString(),
                      }),
                    );
                  },
                ),
                const SizedBox(height: 16),
                ExpenseFormCard(
                  titleController: _expenseTitleController,
                  amountController: _amountController,
                  people: provider.currentRoundChargeMembers,
                  selectedPayer: provider.selectedPayer,
                  onPayerChanged: provider.updateSelectedPayer,
                  onAddExpense: () {
                    final amount = double.tryParse(_amountController.text.trim());
                    if (_expenseTitleController.text.trim().isEmpty) {
                      _showMessage(l10n.text('emptyExpenseTitle'));
                      return;
                    }

                    if (amount == null || amount <= 0) {
                      _showMessage(l10n.text('invalidAmount'));
                      return;
                    }

                    final added = provider.addExpense(title: _expenseTitleController.text, amount: amount);

                    if (!added) {
                      _showMessage(l10n.text('addMembersFirst'));
                      return;
                    }

                    _expenseTitleController.clear();
                    _amountController.clear();
                  },
                ),
                if (provider.isAlcoholMeeting) ...[
                  const SizedBox(height: 16),
                  DrinkOrderFormCard(
                    countController: _drinkCountController,
                    unitPriceController: _drinkPriceController,
                    customBeverageController: _customBeverageController,
                    people: provider.currentRoundChargeMembers,
                    splitMembers: provider.mode == SettlementMode.drinkerAware
                        ? provider.currentRoundDrinkers
                        : provider.currentRoundChargeMembers,
                    isDrinkerAware:
                        provider.mode == SettlementMode.drinkerAware,
                    selectedPayer: provider.selectedDrinkPayer,
                    selectedBeverageType: provider.selectedBeverageType,
                    onPayerChanged: provider.updateSelectedDrinkPayer,
                    onBeverageTypeChanged: provider.updateSelectedBeverageType,
                    onCustomBeverageChanged: provider.updateCustomBeverageName,
                    onAddDrinkOrder: () {
                      final quantity = int.tryParse(_drinkCountController.text);
                      final unitPrice = double.tryParse(_drinkPriceController.text.trim());
                      final requiresCustomName = isCustomBeverageType(provider.selectedBeverageType);

                      if (quantity == null ||
                          quantity <= 0 ||
                          unitPrice == null ||
                          unitPrice <= 0 ||
                          (requiresCustomName && _customBeverageController.text.trim().isEmpty)) {
                        _showMessage(l10n.text('invalidDrinkOrder'));
                        return;
                      }

                      final added = provider.addDrinkOrder(quantity: quantity, unitPrice: unitPrice);

                      if (!added) {
                        final message =
                            provider.mode == SettlementMode.drinkerAware &&
                                provider.currentRoundDrinkers.isEmpty
                            ? l10n.text('noDrinkersConfigured')
                            : l10n.text('invalidDrinkOrder');
                        _showMessage(message);
                        return;
                      }

                      _drinkCountController.clear();
                      _drinkPriceController.clear();
                      _customBeverageController.clear();
                    },
                  ),
                ],
                const SizedBox(height: 16),
                CurrentEntriesCard(
                  expenses: provider.expenses,
                  drinkOrders: provider.drinkOrders,
                  includeDrinkOrders: provider.isAlcoholMeeting,
                  admissionPolicy: provider.admissionPolicy,
                  memberNames: provider.memberNames,
                ),
                const SizedBox(height: 16),
                Text(l10n.text('summarySectionTitle'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                BalanceSummaryCard(balances: provider.balances, people: provider.people),
                const SizedBox(height: 16),
                SettlementSummaryCard(
                  settlements: provider.settlements,
                  participationFeeByMember: provider.participationFeeByMember,
                ),
                const SizedBox(height: 16),
                AccountShareCard(
                  holderController: _holderController,
                  bankController: _bankController,
                  accountController: _accountController,
                  onHolderChanged: (value) {
                    provider.updateAccountInfo(holderName: value);
                  },
                  onBankChanged: (value) {
                    provider.updateAccountInfo(bankName: value);
                  },
                  onAccountChanged: (value) {
                    provider.updateAccountInfo(accountNumber: value);
                  },
                  onShare: () async {
                    if (!provider.accountInfo.isComplete) {
                      _showMessage(l10n.text('shareValidation'));
                      return;
                    }

                    await ShareUtil.shareSettlementSummary(
                      localizations: l10n,
                      accountInfo: provider.accountInfo,
                      expenses: provider.expenses,
                      drinkOrders: provider.drinkOrders,
                      settlements: provider.settlements,
                      participationFeeByMember: provider.participationFeeByMember,
                      roundMembersByRound: provider.roundMembersByRound,
                      roundExemptMembersByRound: provider.roundExemptMembersByRound,
                    );
                  },
                ),
                const SizedBox(height: 16),
                SessionActionCard(
                  onSaveAndReset: () async {
                    final completed = await provider.completeSettlementAndReset();
                    if (!completed) {
                      _showMessage(l10n.text('nothingToSave'));
                      return;
                    }

                    _showMessage(l10n.text('saveAndResetSuccess'));
                  },
                  onClearCurrent: () async {
                    final cleared = await provider.clearCurrentSession();
                    if (!cleared) {
                      _showMessage(l10n.text('nothingToClear'));
                      return;
                    }

                    _showMessage(l10n.text('clearCurrentSuccess'));
                  },
                ),
                const SizedBox(height: 16),
                SettlementHistoryCard(history: provider.history),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
