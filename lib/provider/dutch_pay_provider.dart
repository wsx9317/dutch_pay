import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/admission_policy.dart';
import '../model/account_info.dart';
import '../model/drink_order.dart';
import '../model/expense.dart';
import '../model/member.dart';
import '../model/settlement.dart';
import '../model/settlement_history_record.dart';
import '../model/settlement_mode.dart';
import '../util/local_storage_util.dart';
import '../util/settlement_util.dart';

class DutchPayProvider extends ChangeNotifier {
  DutchPayProvider() : _preferencesFuture = SharedPreferences.getInstance() {
    _applyDraft(_defaultDraftState());
    _initialization = _restoreState();
  }

  final Future<SharedPreferences> _preferencesFuture;
  late final Future<void> _initialization;
  Future<void> _pendingPersistence = Future.value();

  SettlementMode _mode = SettlementMode.equal;
  List<Member> _people = const [];
  List<Expense> _expenses = const [];
  List<DrinkOrder> _drinkOrders = const [];
  int _currentRoundNumber = 1;
  Set<String> _currentRoundMembers = const {};
  Set<String> _currentRoundExemptMembers = const {};
  Set<String> _currentRoundChargedMembers = const {};
  bool _isAlcoholMeeting = false;
  Map<int, Set<String>> _roundMembersByRound = const {};
  Map<int, Set<String>> _roundExemptMembersByRound = const {};
  Map<int, Set<String>> _roundChargedMembersByRound = const {};
  Map<int, String> _roundMemoByRound = const {};
  String _selectedPayer = '';
  String _selectedDrinkPayer = '';
  String _selectedBeverageType = 'soju';
  String _customBeverageName = '';
  AdmissionPolicy _admissionPolicy = const AdmissionPolicy();
  AccountInfo _accountInfo = const AccountInfo();
  Locale _locale = const Locale('ko');
  List<SettlementHistoryRecord> _history = const [];
  bool _isReady = false;
  bool _hasActiveMeeting = false;
  String _organizerName = '';

  Future<void> get ready => _initialization;
  Future<void> persistNow() => _queuePersist(reportErrors: false, swallowErrors: false);
  bool get isReady => _isReady;
  SettlementMode get mode => _mode;
  List<Member> get people => List.unmodifiable(_people);
  List<Member> get drinkers => _people.where((member) => member.isDrinker).toList(growable: false);
  int get currentRoundNumber => _currentRoundNumber;
  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<DrinkOrder> get drinkOrders => List.unmodifiable(_drinkOrders);
  List<Member> get currentRoundMembers => _people.where((member) => _currentRoundMembers.contains(member.name)).toList(growable: false);
  List<Member> get currentRoundExemptMembers =>
      _people.where((member) => _currentRoundExemptMembers.contains(member.name)).toList(growable: false);
  List<Member> get currentRoundChargedMembers =>
      _people.where((member) => _currentRoundChargedMembers.contains(member.name)).toList(growable: false);
  List<Member> get currentRoundChargeMembers =>
      currentRoundMembers.where((member) => !_currentRoundExemptMembers.contains(member.name)).toList(growable: false);
  List<Member> get currentRoundDrinkers => currentRoundChargeMembers.where((member) => member.isDrinker).toList(growable: false);
  bool get isAlcoholMeeting => _isAlcoholMeeting;
  Map<int, List<String>> get roundMembersByRound => _serializeRoundStateMap(_roundMembersByRound);
  Map<int, List<String>> get roundExemptMembersByRound => _serializeRoundStateMap(_roundExemptMembersByRound);
  Map<int, List<String>> get roundChargedMembersByRound => _serializeRoundStateMap(_roundChargedMembersByRound);
  Map<int, String> get roundMemoByRound => Map.unmodifiable(_roundMemoByRound);
  String roundMemo(int roundNumber) => _roundMemoByRound[roundNumber] ?? '';
  String get selectedPayer => _selectedPayer;
  String get selectedDrinkPayer => _selectedDrinkPayer;
  String get selectedBeverageType => _selectedBeverageType;
  String get customBeverageName => _customBeverageName;
  AdmissionPolicy get admissionPolicy => _admissionPolicy;
  AccountInfo get accountInfo => _accountInfo;
  Locale get locale => _locale;
  List<SettlementHistoryRecord> get history => List.unmodifiable(_history);
  bool get hasActiveMeeting => _hasActiveMeeting;
  String get organizerName => _organizerName;

  List<String> get memberNames {
    final uniqueNames = <String>{};
    final orderedNames = <String>[];

    for (final member in _people) {
      if (uniqueNames.add(member.name)) {
        orderedNames.add(member.name);
      }
    }

    return List.unmodifiable(orderedNames);
  }

  List<Expense> get effectiveExpenses =>
      buildEffectiveExpenses(expenses: _expenses, drinkOrders: _drinkOrders, includeDrinkOrders: _isAlcoholMeeting);

  double get _effectiveExpenseTotal => effectiveExpenses.fold<double>(0, (sum, expense) => sum + expense.amount);

  Map<String, double> get balances {
    return applyAdmissionPolicyPerRound(
      expenses: effectiveExpenses,
      policy: _admissionPolicy,
      memberNames: memberNames,
      roundChargedMembersByRound: roundChargedMembersByRound,
      organizerName: _organizerName,
    );
  }

  List<Settlement> get settlements => generateOrganizerSettlements(balances, _organizerName);
  Map<String, double> get participationFeeByMember {
    if (_effectiveExpenseTotal > 0 || !_admissionPolicy.enabled || _admissionPolicy.feeAmount <= 0) {
      return const {};
    }

    final validNames = memberNames.toSet();
    final due = <String, double>{};
    for (final chargedMembers in _roundChargedMembersByRound.values) {
      for (final member in chargedMembers.where((member) => validNames.contains(member) && member != _organizerName)) {
        due[member] = (due[member] ?? 0) + _admissionPolicy.feeAmount;
      }
    }

    return due;
  }

  // Total admission fee owed across every round's chosen payers (organizer never pays themselves).
  double get _admissionTotalAcrossRounds {
    if (!_admissionPolicy.enabled || _admissionPolicy.feeAmount <= 0) {
      return 0;
    }

    final validNames = memberNames.toSet();
    final chargeCount = _roundChargedMembersByRound.values.fold<int>(
      0,
      (sum, chargedMembers) => sum + chargedMembers.where((member) => validNames.contains(member) && member != _organizerName).length,
    );

    return _admissionPolicy.feeAmount * chargeCount;
  }

  double get totalSpent {
    if (_effectiveExpenseTotal > 0) {
      return _effectiveExpenseTotal;
    }

    return _admissionTotalAcrossRounds;
  }

  int get activeEntryCount {
    final hasChargedMembers = _roundChargedMembersByRound.values.any(
      (chargedMembers) => chargedMembers.any((member) => memberNames.contains(member) && member != _organizerName),
    );
    return _expenses.length +
        (_isAlcoholMeeting ? _drinkOrders.length : 0) +
        (_admissionPolicy.enabled && _admissionPolicy.feeAmount > 0 && hasChargedMembers ? 1 : 0);
  }

  bool get hasPeople => _people.isNotEmpty;
  bool get hasDrinkers => drinkers.isNotEmpty;

  bool addPerson(String name, {required bool isDrinker}) {
    final normalized = name.trim();
    if (normalized.isEmpty || _people.any((member) => member.name == normalized)) {
      return false;
    }
    _people = [..._people, Member(name: normalized, isDrinker: isDrinker)];
    _currentRoundMembers = {..._currentRoundMembers, normalized};
    _syncCurrentRoundSnapshot();
    // A newly added member joins the current round's split immediately, even if entries already exist there.
    _resyncRoundParticipants(_currentRoundNumber);

    if (_selectedPayer.isEmpty) {
      _selectedPayer = normalized;
    }

    if (_selectedDrinkPayer.isEmpty) {
      _selectedDrinkPayer = normalized;
    }

    _notifyAndPersist();
    return true;
  }

  void toggleMemberDrinker(String name) {
    final index = _people.indexWhere((member) => member.name == name);
    if (index < 0) {
      return;
    }

    final updatedMember = _people[index].copyWith(isDrinker: !_people[index].isDrinker);

    final updatedPeople = [..._people];
    updatedPeople[index] = updatedMember;
    _people = updatedPeople;

    _notifyAndPersist();
  }

  /// Renames a member everywhere in the active meeting, including past rounds
  /// and already-entered payments. Stored settlement history is intentionally
  /// not changed.
  bool renameMember(String oldName, String newName) {
    final normalized = newName.trim();
    if (normalized.isEmpty || normalized == oldName ||
        _people.any((member) => member.name == normalized)) {
      return false;
    }
    final index = _people.indexWhere((member) => member.name == oldName);
    if (index < 0) return false;

    _people = [..._people]..[index] = _people[index].copyWith(name: normalized);
    List<String> replaceNames(List<String> names) => names.map((name) => name == oldName ? normalized : name).toList()..sort();
    Set<String> replaceSet(Set<String> names) => names.map((name) => name == oldName ? normalized : name).toSet();
    _currentRoundMembers = replaceSet(_currentRoundMembers);
    _currentRoundExemptMembers = replaceSet(_currentRoundExemptMembers);
    _currentRoundChargedMembers = replaceSet(_currentRoundChargedMembers);
    _roundMembersByRound = _roundMembersByRound.map((round, names) => MapEntry(round, replaceSet(names)));
    _roundExemptMembersByRound = _roundExemptMembersByRound.map((round, names) => MapEntry(round, replaceSet(names)));
    _roundChargedMembersByRound = _roundChargedMembersByRound.map((round, names) => MapEntry(round, replaceSet(names)));
    _expenses = _expenses.map((expense) => Expense(
      title: expense.title,
      payer: expense.payer == oldName ? normalized : expense.payer,
      amount: expense.amount,
      participants: replaceNames(expense.participants),
      roundNumber: expense.roundNumber,
    )).toList();
    _drinkOrders = _drinkOrders.map((order) => DrinkOrder(
      beverageType: order.beverageType,
      quantity: order.quantity,
      unitPrice: order.unitPrice,
      payer: order.payer == oldName ? normalized : order.payer,
      participants: replaceNames(order.participants),
      roundNumber: order.roundNumber,
    )).toList();
    if (_selectedPayer == oldName) _selectedPayer = normalized;
    if (_selectedDrinkPayer == oldName) _selectedDrinkPayer = normalized;
    if (_organizerName == oldName) _organizerName = normalized;
    _notifyAndPersist();
    return true;
  }

  bool toggleCurrentRoundMember(String name) {
    if (!_people.any((member) => member.name == name)) {
      return false;
    }

    final nextMembers = {..._currentRoundMembers};
    if (nextMembers.contains(name) && nextMembers.length == 1) {
      return false;
    }

    if (nextMembers.contains(name)) {
      nextMembers.remove(name);
    } else {
      nextMembers.add(name);
      _currentRoundChargedMembers = {..._currentRoundChargedMembers}..remove(name);
    }

    _currentRoundMembers = nextMembers;
    _sanitizeSelections();
    _syncCurrentRoundSnapshot();
    _resyncRoundParticipants(_currentRoundNumber);
    _notifyAndPersist();
    return true;
  }

  bool toggleCurrentRoundExemptMember(String name) {
    if (!_currentRoundMembers.contains(name)) {
      return false;
    }

    final nextExemptMembers = {..._currentRoundExemptMembers};
    if (nextExemptMembers.contains(name)) {
      nextExemptMembers.remove(name);
    } else {
      if (_currentRoundMembers.length - nextExemptMembers.length <= 1) {
        return false;
      }
      nextExemptMembers.add(name);
    }

    _currentRoundExemptMembers = nextExemptMembers;
    _sanitizeSelections();
    _syncCurrentRoundSnapshot();
    _resyncRoundParticipants(_currentRoundNumber);
    _notifyAndPersist();
    return true;
  }

  bool toggleCurrentRoundChargedMember(String name) {
    if (!_people.any((member) => member.name == name)) {
      return false;
    }

    final nextChargedMembers = {..._currentRoundChargedMembers};
    if (nextChargedMembers.contains(name)) {
      nextChargedMembers.remove(name);
      _currentRoundMembers = {..._currentRoundMembers, name};
    } else {
      // A participation-fee-only member does not share food or alcohol for
      // this round. Keep at least one normal attendee in the round.
      if (!_currentRoundMembers.contains(name) || _currentRoundMembers.length <= 1) {
        return false;
      }
      nextChargedMembers.add(name);
      _currentRoundMembers = {..._currentRoundMembers}..remove(name);
      _currentRoundExemptMembers = {..._currentRoundExemptMembers}..remove(name);
    }

    _currentRoundChargedMembers = nextChargedMembers;
    _sanitizeSelections();
    _syncCurrentRoundSnapshot();
    _notifyAndPersist();
    return true;
  }

  // Round-aware wrappers so past rounds' attendance/exemption/fee choices stay editable, not just the active round.
  bool toggleRoundMember(int round, String name) {
    if (round == _currentRoundNumber) {
      return toggleCurrentRoundMember(name);
    }

    if (!_people.any((member) => member.name == name)) {
      return false;
    }

    final members = {...(_roundMembersByRound[round] ?? const <String>{})};
    if (members.contains(name) && members.length == 1) {
      return false;
    }

    if (members.contains(name)) {
      members.remove(name);
    } else {
      members.add(name);
    }

    _roundMembersByRound = {..._roundMembersByRound, round: members};
    _roundExemptMembersByRound = {
      ..._roundExemptMembersByRound,
      round: {...(_roundExemptMembersByRound[round] ?? const <String>{})}..removeWhere((member) => !members.contains(member)),
    };
    _roundChargedMembersByRound = {
      ..._roundChargedMembersByRound,
      round: {...(_roundChargedMembersByRound[round] ?? const <String>{})},
    };
    _resyncRoundParticipants(round);
    _notifyAndPersist();
    return true;
  }

  bool toggleRoundExemptMember(int round, String name) {
    if (round == _currentRoundNumber) {
      return toggleCurrentRoundExemptMember(name);
    }

    final members = _roundMembersByRound[round] ?? const <String>{};
    if (!members.contains(name)) {
      return false;
    }

    final exemptMembers = {...(_roundExemptMembersByRound[round] ?? const <String>{})};
    if (exemptMembers.contains(name)) {
      exemptMembers.remove(name);
    } else {
      if (members.length - exemptMembers.length <= 1) {
        return false;
      }
      exemptMembers.add(name);
    }

    _roundExemptMembersByRound = {..._roundExemptMembersByRound, round: exemptMembers};
    _resyncRoundParticipants(round);
    _notifyAndPersist();
    return true;
  }

  bool toggleRoundChargedMember(int round, String name) {
    if (round == _currentRoundNumber) {
      return toggleCurrentRoundChargedMember(name);
    }

    if (!_people.any((member) => member.name == name)) {
      return false;
    }

    final members = {...(_roundMembersByRound[round] ?? const <String>{})};
    final chargedMembers = {...(_roundChargedMembersByRound[round] ?? const <String>{})};
    if (chargedMembers.contains(name)) {
      chargedMembers.remove(name);
      members.add(name);
    } else {
      if (!members.contains(name) || members.length <= 1) return false;
      chargedMembers.add(name);
      members.remove(name);
    }

    _roundMembersByRound = {..._roundMembersByRound, round: members};
    _roundExemptMembersByRound = {
      ..._roundExemptMembersByRound,
      round: {...(_roundExemptMembersByRound[round] ?? const <String>{})}..remove(name),
    };
    _roundChargedMembersByRound = {..._roundChargedMembersByRound, round: chargedMembers};
    _resyncRoundParticipants(round);
    _notifyAndPersist();
    return true;
  }

  void moveToNextRound() {
    _syncCurrentRoundSnapshot();
    _currentRoundNumber += 1;
    _currentRoundMembers = {...memberNames};
    _currentRoundExemptMembers = {..._currentRoundExemptMembers};
    // Participation fee payers must be re-chosen for each new round.
    _currentRoundChargedMembers = const {};
    _sanitizeSelections();
    _syncCurrentRoundSnapshot();
    _notifyAndPersist();
  }

  void updateMode(SettlementMode mode) {
    _mode = mode;
    _notifyAndPersist();
  }

  void updateAlcoholMeeting(bool enabled) {
    _isAlcoholMeeting = enabled;
    if (!enabled) {
      _mode = SettlementMode.equal;
    }
    _notifyAndPersist();
  }

  void updateSelectedPayer(String payer) {
    if (!currentRoundChargeMembers.any((member) => member.name == payer)) {
      return;
    }

    _selectedPayer = payer;
    _notifyAndPersist();
  }

  void updateSelectedDrinkPayer(String payer) {
    if (!currentRoundChargeMembers.any((member) => member.name == payer)) {
      return;
    }

    _selectedDrinkPayer = payer;
    _notifyAndPersist();
  }

  void updateRoundMemo(int roundNumber, String memo) {
    final trimmed = memo.trim();
    final updated = {..._roundMemoByRound};
    if (trimmed.isEmpty) {
      updated.remove(roundNumber);
    } else {
      updated[roundNumber] = trimmed;
    }
    _roundMemoByRound = updated;
    _notifyAndPersist();
  }

  void updateSelectedBeverageType(String beverageType) {
    _selectedBeverageType = beverageType;
    if (beverageType != 'custom') {
      _customBeverageName = '';
    }
    _notifyAndPersist();
  }

  void updateCustomBeverageName(String value) {
    _customBeverageName = value;
    _notifyAndPersist();
  }

  void updateAdmissionEnabled(bool enabled) {
    _admissionPolicy = _admissionPolicy.copyWith(enabled: enabled);
    _notifyAndPersist();
  }

  void updateAdmissionFeeAmount(double feeAmount) {
    _admissionPolicy = _admissionPolicy.copyWith(feeAmount: feeAmount);
    _notifyAndPersist();
  }

  bool addExpense({required String title, required double amount}) {
    final normalizedTitle = title.trim();
    final participants = currentRoundChargeMembers.map((member) => member.name).toList()..sort();
    final alcoholTotal = _drinkOrders
        .where((order) => order.roundNumber == _currentRoundNumber)
        .fold<double>(0, (sum, order) => sum + order.totalPrice);

    if (normalizedTitle.isEmpty || amount <= 0 || amount < alcoholTotal || participants.isEmpty || _selectedPayer.isEmpty) {
      return false;
    }

    _expenses = [
      ..._expenses,
      Expense(title: normalizedTitle, payer: _selectedPayer, amount: amount, participants: participants, roundNumber: _currentRoundNumber),
    ];
    _notifyAndPersist();
    return true;
  }

  bool addDrinkOrder({required int quantity, required double unitPrice}) {
    if (!_isAlcoholMeeting) {
      return false;
    }

    final beverageName = _selectedBeverageType == 'custom' ? _customBeverageName.trim() : _selectedBeverageType;
    final participants =
        (_mode == SettlementMode.drinkerAware ? currentRoundDrinkers : currentRoundChargeMembers).map((member) => member.name).toList()
          ..sort();
    if (quantity <= 0 || unitPrice <= 0 || participants.isEmpty || _selectedDrinkPayer.isEmpty) {
      return false;
    }
    if (beverageName.isEmpty) {
      return false;
    }

    final existingIndex = _drinkOrders.indexWhere(
      (order) =>
          order.roundNumber == _currentRoundNumber &&
          order.beverageType == beverageName &&
          order.unitPrice == unitPrice,
    );
    final payer = _organizerName.isNotEmpty ? _organizerName : _selectedDrinkPayer;
    if (existingIndex >= 0) {
      final existing = _drinkOrders[existingIndex];
      final updated = [..._drinkOrders];
      updated[existingIndex] = DrinkOrder(
        beverageType: existing.beverageType,
        quantity: existing.quantity + quantity,
        unitPrice: existing.unitPrice,
        payer: payer,
        participants: participants,
        roundNumber: existing.roundNumber,
      );
      _drinkOrders = updated;
    } else {
      _drinkOrders = [
        ..._drinkOrders,
        DrinkOrder(
          beverageType: beverageName,
          quantity: quantity,
          unitPrice: unitPrice,
          payer: payer,
          participants: participants,
          roundNumber: _currentRoundNumber,
        ),
      ];
    }
    if (_selectedBeverageType == 'custom') {
      _customBeverageName = '';
    }
    _notifyAndPersist();
    return true;
  }

  bool updateExpense(Expense original, {required String title, required double amount, required List<String> participants}) {
    final index = _expenses.indexOf(original);
    final normalizedParticipants = participants.toSet().where(memberNames.toSet().contains).toList()..sort();
    final normalizedTitle = title.trim();

    if (index < 0 || normalizedTitle.isEmpty || amount <= 0 || normalizedParticipants.isEmpty) {
      return false;
    }

    final updated = [..._expenses];
    updated[index] = Expense(
      title: normalizedTitle,
      payer: original.payer,
      amount: amount,
      participants: normalizedParticipants,
      roundNumber: original.roundNumber,
    );
    _expenses = updated;
    _notifyAndPersist();
    return true;
  }

  bool updateDrinkOrder(DrinkOrder original, {required int quantity, required double unitPrice, required List<String> participants}) {
    final index = _drinkOrders.indexOf(original);
    final normalizedParticipants = participants.toSet().where(memberNames.toSet().contains).toList()..sort();

    if (index < 0 || quantity <= 0 || unitPrice <= 0 || normalizedParticipants.isEmpty) {
      return false;
    }

    final updated = [..._drinkOrders];
    updated[index] = DrinkOrder(
      beverageType: original.beverageType,
      quantity: quantity,
      unitPrice: unitPrice,
      payer: _organizerName.isNotEmpty ? _organizerName : original.payer,
      participants: normalizedParticipants,
      roundNumber: original.roundNumber,
    );
    _drinkOrders = updated;
    _notifyAndPersist();
    return true;
  }

  bool deleteDrinkOrder(DrinkOrder original) {
    final index = _drinkOrders.indexOf(original);
    if (index < 0) return false;
    final updated = [..._drinkOrders]..removeAt(index);
    _drinkOrders = updated;
    _notifyAndPersist();
    return true;
  }

  // Members registered for a round when it was active, falling back to everyone for legacy rounds.
  List<String> roundMemberCandidates(int roundNumber) {
    final registered = _roundMembersByRound[roundNumber];
    if (registered != null && registered.isNotEmpty) {
      return registered.toList()..sort();
    }

    return memberNames;
  }

  void updateAccountInfo({String? holderName, String? bankName, String? accountNumber}) {
    final digitsOnlyAccountNumber = accountNumber?.replaceAll(RegExp(r'[^0-9]'), '');
    _accountInfo = _accountInfo.copyWith(
      holderName: holderName,
      bankName: bankName,
      accountNumber: digitsOnlyAccountNumber,
    );
    _notifyAndPersist();
  }

  void toggleLocale() {
    _locale = _locale.languageCode == 'ko' ? const Locale('en') : const Locale('ko');
    _notifyAndPersist();
  }

  bool startMeeting({
    required bool isAlcoholMeeting,
    required double participationFee,
    required String organizerName,
    bool participationFeeEnabled = false,
    SettlementMode settlementMode = SettlementMode.equal,
  }) {
    final normalizedOrganizer = organizerName.trim();
    if (normalizedOrganizer.isEmpty) {
      return false;
    }

    final effectiveParticipationFee = participationFeeEnabled ? (participationFee > 0 ? participationFee : 0.0) : 0.0;
    final effectiveMode = isAlcoholMeeting ? settlementMode : SettlementMode.equal;

    _resetCurrentDraft();
    _hasActiveMeeting = true;
    _organizerName = normalizedOrganizer;
    // The organizer is always part of the split too, so add them as the first member automatically.
    _people = [Member(name: normalizedOrganizer, isDrinker: isAlcoholMeeting)];
    _currentRoundMembers = {normalizedOrganizer};
    // The meeting organizer always pays, so pre-select them as the default payer.
    _selectedPayer = normalizedOrganizer;
    _selectedDrinkPayer = normalizedOrganizer;
    _isAlcoholMeeting = isAlcoholMeeting;
    _mode = effectiveMode;
    _admissionPolicy = AdmissionPolicy(
      enabled: participationFeeEnabled && effectiveParticipationFee > 0,
      feeAmount: effectiveParticipationFee,
    );
    _syncCurrentRoundSnapshot();

    _notifyAndPersist();
    return true;
  }

  Future<bool> completeSettlementAndReset() async {
    if (effectiveExpenses.isEmpty && participationFeeByMember.isEmpty) {
      return false;
    }

    final record = SettlementHistoryRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      createdAt: DateTime.now(),
      mode: _mode,
      people: List<Member>.from(_people),
      expenses: List<Expense>.from(_expenses),
      drinkOrders: List<DrinkOrder>.from(_drinkOrders),
      settlements: List<Settlement>.from(settlements),
      participationFeeByMember: Map<String, double>.from(participationFeeByMember),
      roundMembersByRound: roundMembersByRound,
      roundExemptMembersByRound: roundExemptMembersByRound,
      roundMemoByRound: roundMemoByRound,
      roundChargedMembersByRound: roundChargedMembersByRound,
      accountInfo: _accountInfo,
      totalSpent: totalSpent,
    );

    _history = [record, ..._history];
    _resetCurrentDraft();
    notifyListeners();
    await persistNow();
    return true;
  }

  Future<bool> clearCurrentSession() async {
    if (_people.isEmpty &&
        _expenses.isEmpty &&
        _drinkOrders.isEmpty &&
        !_accountInfo.isComplete &&
        !_hasActiveMeeting &&
        _organizerName.isEmpty) {
      return false;
    }

    _resetCurrentDraft();
    notifyListeners();
    await persistNow();
    return true;
  }

  Future<void> _restoreState() async {
    final preferences = await _preferencesFuture;
    final draft = LocalStorageUtil.readDraft(preferences);
    final historyJson = LocalStorageUtil.readHistory(preferences);

    _history = historyJson.map(SettlementHistoryRecord.fromJson).toList(growable: false);

    if (draft != null) {
      _applyDraft(draft);
    } else {
      await persistNow();
    }

    _isReady = true;
    notifyListeners();
  }

  void _notifyAndPersist() {
    notifyListeners();
    unawaited(_queuePersist(reportErrors: true, swallowErrors: true));
  }

  Future<void> _queuePersist({
    required bool reportErrors,
    required bool swallowErrors,
  }) {
    final nextPersistence = _pendingPersistence.then<void>((_) => _persist());
    _pendingPersistence = nextPersistence.catchError((Object error, StackTrace stackTrace) {
      if (reportErrors) {
        _reportPersistError(error, stackTrace);
      }
    });
    return swallowErrors ? _pendingPersistence : nextPersistence;
  }

  void _reportPersistError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'dutch_pay',
        context: ErrorDescription('while persisting the current settlement draft'),
      ),
    );
  }

  Future<void> _persist() async {
    final preferences = await _preferencesFuture;
    await LocalStorageUtil.writeDraft(preferences, _draftToJson());
    await LocalStorageUtil.writeHistory(preferences, _history.map((record) => record.toJson()).toList());
  }

  void _applyDraft(Map<String, dynamic> draft) {
    _mode = SettlementModeX.fromName(draft['mode']?.toString());
    _people =
        (draft['people'] as List<dynamic>? ?? const []).map((item) => Member.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    _expenses =
        (draft['expenses'] as List<dynamic>? ?? const []).map((item) => Expense.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    _drinkOrders =
        (draft['drinkOrders'] as List<dynamic>? ?? const [])
            .map((item) => DrinkOrder.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
    _currentRoundNumber = (draft['currentRoundNumber'] as num?)?.toInt() ?? 1;
    _currentRoundMembers = {...(draft['currentRoundMembers'] as List<dynamic>? ?? const []).map((item) => item.toString())};
    _currentRoundExemptMembers = {...(draft['currentRoundExemptMembers'] as List<dynamic>? ?? const []).map((item) => item.toString())};
    _currentRoundChargedMembers = {...(draft['currentRoundChargedMembers'] as List<dynamic>? ?? const []).map((item) => item.toString())};
    _isAlcoholMeeting = draft['isAlcoholMeeting'] as bool? ?? false;
    _roundMembersByRound = _parseRoundStateMap(draft['roundMembersByRound'] as Map?);
    _roundExemptMembersByRound = _parseRoundStateMap(draft['roundExemptMembersByRound'] as Map?);
    _roundChargedMembersByRound = _parseRoundStateMap(draft['roundChargedMembersByRound'] as Map?);
    _roundMemoByRound = _parseRoundMemoMap(draft['roundMemoByRound'] as Map?);
    _selectedPayer = draft['selectedPayer']?.toString() ?? '';
    _selectedDrinkPayer = draft['selectedDrinkPayer']?.toString() ?? '';
    _selectedBeverageType = draft['selectedBeverageType']?.toString() ?? 'soju';
    _customBeverageName = draft['customBeverageName']?.toString() ?? '';
    _admissionPolicy = AdmissionPolicy.fromJson(Map<String, dynamic>.from(draft['admissionPolicy'] as Map? ?? const <String, dynamic>{}));
    _accountInfo = AccountInfo.fromJson(Map<String, dynamic>.from(draft['accountInfo'] as Map? ?? const <String, dynamic>{}));
    _locale = Locale(draft['locale']?.toString() ?? 'ko');
    _hasActiveMeeting = draft['hasActiveMeeting'] as bool? ?? false;
    _organizerName = draft['organizerName']?.toString() ?? '';
    _sanitizeSelections();
  }

  Map<String, dynamic> _draftToJson() {
    return {
      'mode': _mode.name,
      'people': _people.map((member) => member.toJson()).toList(),
      'expenses': _expenses.map((expense) => expense.toJson()).toList(),
      'drinkOrders': _drinkOrders.map((order) => order.toJson()).toList(),
      'currentRoundNumber': _currentRoundNumber,
      'currentRoundMembers': _currentRoundMembers.toList()..sort(),
      'currentRoundExemptMembers': _currentRoundExemptMembers.toList()..sort(),
      'currentRoundChargedMembers': _currentRoundChargedMembers.toList()..sort(),
      'isAlcoholMeeting': _isAlcoholMeeting,
      'roundMembersByRound': roundMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundExemptMembersByRound': roundExemptMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundChargedMembersByRound': roundChargedMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundMemoByRound': roundMemoByRound.map((key, value) => MapEntry(key.toString(), value)),
      'selectedParticipants': memberNames,
      'selectedPayer': _selectedPayer,
      'selectedDrinkPayer': _selectedDrinkPayer,
      'selectedBeverageType': _selectedBeverageType,
      'customBeverageName': _customBeverageName,
      'admissionPolicy': _admissionPolicy.toJson(),
      'accountInfo': _accountInfo.toJson(),
      'locale': _locale.languageCode,
      'hasActiveMeeting': _hasActiveMeeting,
      'organizerName': _organizerName,
    };
  }

  void _resetCurrentDraft() {
    _people = const [];
    _expenses = const [];
    _drinkOrders = const [];
    _currentRoundNumber = 1;
    _currentRoundMembers = const {};
    _currentRoundExemptMembers = const {};
    _currentRoundChargedMembers = const {};
    _isAlcoholMeeting = false;
    _roundMembersByRound = const {};
    _roundExemptMembersByRound = const {};
    _roundChargedMembersByRound = const {};
    _roundMemoByRound = const {};
    _selectedPayer = '';
    _selectedDrinkPayer = '';
    _selectedBeverageType = 'soju';
    _customBeverageName = '';
    _admissionPolicy = const AdmissionPolicy();
    _accountInfo = const AccountInfo();
    _hasActiveMeeting = false;
    _organizerName = '';
  }

  void _sanitizeSelections() {
    // Self-heal sessions started before the organizer was auto-added as a member.
    if (_hasActiveMeeting && _organizerName.isNotEmpty && !_people.any((member) => member.name == _organizerName)) {
      _people = [Member(name: _organizerName, isDrinker: _isAlcoholMeeting), ..._people];
      _currentRoundMembers = {..._currentRoundMembers, _organizerName};
    }

    final validNames = memberNames.toSet();
    final normalizedParticipants = [...validNames]..sort();
    _currentRoundMembers = {..._currentRoundMembers.where(validNames.contains)};
    if (_currentRoundMembers.isEmpty && validNames.isNotEmpty) {
      _currentRoundMembers = {...validNames};
    }
    _currentRoundExemptMembers = {
      ..._currentRoundExemptMembers.where((member) => validNames.contains(member) && _currentRoundMembers.contains(member)),
    };
    _currentRoundChargedMembers = {
      ..._currentRoundChargedMembers.where(validNames.contains),
    };
    _roundMembersByRound = _roundMembersByRound.map((round, members) => MapEntry(round, members.where(validNames.contains).toSet()));
    _roundExemptMembersByRound = _roundExemptMembersByRound.map(
      (round, members) => MapEntry(
        round,
        members.where((member) {
          final roundMembers = _roundMembersByRound[round] ?? const <String>{};
          return validNames.contains(member) && roundMembers.contains(member);
        }).toSet(),
      ),
    );
    _roundChargedMembersByRound = _roundChargedMembersByRound.map(
      (round, members) => MapEntry(round, members.where(validNames.contains).toSet()),
    );

    if (validNames.isNotEmpty) {
      _expenses = _expenses
          .map(
            (expense) => Expense(
              title: expense.title,
              payer: expense.payer,
              amount: expense.amount,
              participants: _normalizeParticipants(expense.participants, normalizedParticipants),
              roundNumber: expense.roundNumber,
            ),
          )
          .toList(growable: false);

      _drinkOrders = _drinkOrders
          .map(
            (order) => DrinkOrder(
              beverageType: order.beverageType,
              quantity: order.quantity,
              unitPrice: order.unitPrice,
              payer: order.payer,
              participants: _normalizeParticipants(order.participants, drinkers.map((member) => member.name).toList()..sort()),
              roundNumber: order.roundNumber,
            ),
          )
          .toList(growable: false);
    }

    if (!currentRoundChargeMembers.any((member) => member.name == _selectedPayer)) {
      _selectedPayer = currentRoundChargeMembers.isNotEmpty ? currentRoundChargeMembers.first.name : '';
    }

    if (!currentRoundChargeMembers.any((member) => member.name == _selectedDrinkPayer)) {
      _selectedDrinkPayer = currentRoundChargeMembers.isNotEmpty ? currentRoundChargeMembers.first.name : '';
    }

    _syncCurrentRoundSnapshot();
    // Retroactively fold a just-self-healed organizer into this round's already-recorded entries too.
    _resyncRoundParticipants(_currentRoundNumber);
  }

  Map<String, dynamic> _defaultDraftState() {
    return {
      'mode': SettlementMode.equal.name,
      'people': const <Map<String, dynamic>>[],
      'expenses': const <Map<String, dynamic>>[],
      'drinkOrders': const <Map<String, dynamic>>[],
      'currentRoundNumber': 1,
      'currentRoundMembers': const <String>[],
      'currentRoundExemptMembers': const [],
      'currentRoundChargedMembers': const <String>[],
      'isAlcoholMeeting': false,
      'roundMembersByRound': const <String, List<String>>{},
      'roundExemptMembersByRound': const <String, List<String>>{},
      'roundChargedMembersByRound': const <String, List<String>>{},
      'roundMemoByRound': const <String, String>{},
      'selectedParticipants': const <String>[],
      'selectedPayer': '',
      'selectedDrinkPayer': '',
      'selectedBeverageType': 'soju',
      'customBeverageName': '',
      'admissionPolicy': const AdmissionPolicy().toJson(),
      'accountInfo': const AccountInfo().toJson(),
      'locale': 'ko',
      'hasActiveMeeting': false,
      'organizerName': '',
    };
  }

  List<String> _normalizeParticipants(List<String> participants, List<String> fallback) {
    final validParticipants = participants.where(memberNames.toSet().contains).toSet().toList()..sort();
    if (validParticipants.isNotEmpty) {
      return validParticipants;
    }

    return [...fallback];
  }

  void _syncCurrentRoundSnapshot() {
    if (_currentRoundMembers.isEmpty) {
      return;
    }

    _roundMembersByRound = {
      ..._roundMembersByRound,
      _currentRoundNumber: {..._currentRoundMembers},
    };
    _roundExemptMembersByRound = {
      ..._roundExemptMembersByRound,
      _currentRoundNumber: {..._currentRoundExemptMembers},
    };
    _roundChargedMembersByRound = {
      ..._roundChargedMembersByRound,
      _currentRoundNumber: {..._currentRoundChargedMembers},
    };
  }

  // Keeps a round's already-recorded expenses/drink orders in sync with its current member/exempt selection,
  // so toggling attendance or exemption immediately changes that round's split instead of only affecting future entries.
  void _resyncRoundParticipants(int round) {
    final members = _roundMembersByRound[round] ?? const <String>{};
    final exempt = _roundExemptMembersByRound[round] ?? const <String>{};
    final chargeMembers = members.difference(exempt).toList()..sort();

    if (chargeMembers.isEmpty) {
      return;
    }

    final chargeMemberNames = chargeMembers.toSet();
    final drinkChargeMembers =
        _people
            .where((member) => chargeMemberNames.contains(member.name) && (_mode != SettlementMode.drinkerAware || member.isDrinker))
            .map((member) => member.name)
            .toList()
          ..sort();
    final drinkParticipants = drinkChargeMembers.isEmpty ? chargeMembers : drinkChargeMembers;

    _expenses = _expenses
        .map(
          (expense) =>
              expense.roundNumber == round
                  ? Expense(
                    title: expense.title,
                    payer: expense.payer,
                    amount: expense.amount,
                    participants: chargeMembers,
                    roundNumber: round,
                  )
                  : expense,
        )
        .toList(growable: false);

    _drinkOrders = _drinkOrders
        .map(
          (order) =>
              order.roundNumber == round
                  ? DrinkOrder(
                    beverageType: order.beverageType,
                    quantity: order.quantity,
                    unitPrice: order.unitPrice,
                    payer: order.payer,
                    participants: drinkParticipants,
                    roundNumber: round,
                  )
                  : order,
        )
        .toList(growable: false);
  }

  Map<int, List<String>> _serializeRoundStateMap(Map<int, Set<String>> source) {
    final sortedKeys = source.keys.toList()..sort();
    return {for (final key in sortedKeys) key: source[key]!.toList()..sort()};
  }

  Map<int, Set<String>> _parseRoundStateMap(Map? json) {
    if (json == null) {
      return const <int, Set<String>>{};
    }

    return json.map(
      (key, value) =>
          MapEntry(int.tryParse(key.toString()) ?? 1, {...(value as List<dynamic>? ?? const []).map((item) => item.toString())}),
    );
  }

  Map<int, String> _parseRoundMemoMap(Map? json) {
    if (json == null) {
      return const <int, String>{};
    }

    return json.map((key, value) => MapEntry(int.tryParse(key.toString()) ?? 1, value.toString()));
  }
}
