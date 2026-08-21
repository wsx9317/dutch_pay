import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../common/app_localizations.dart';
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
    _locale = AppLocalizations.resolveLocale(ui.PlatformDispatcher.instance.locale);
    _initialization = _restoreState();
  }

  final Future<SharedPreferences> _preferencesFuture;
  late final Future<void> _initialization;

  SettlementMode _mode = SettlementMode.equal;
  List<Member> _people = const [];
  List<Expense> _expenses = const [];
  List<DrinkOrder> _drinkOrders = const [];
  int _currentRoundNumber = 1;
  String _currentRoundTitle = '';
  Set<String> _currentRoundMembers = const {};
  Set<String> _currentRoundExemptMembers = const {};
  bool _isAlcoholMeeting = false;
  Map<int, Set<String>> _roundMembersByRound = const {};
  Map<int, Set<String>> _roundExemptMembersByRound = const {};
  Map<int, String> _roundTitlesByRound = const {};
  String _selectedPayer = '';
  String _selectedDrinkPayer = '';
  String _selectedBeverageType = 'soju';
  String _customBeverageName = '';
  String _organizerName = '';
  AdmissionPolicy _admissionPolicy = const AdmissionPolicy();
  AccountInfo _accountInfo = const AccountInfo();
  Locale _locale = const Locale('en');
  List<SettlementHistoryRecord> _history = const [];
  bool _isReady = false;

  Future<void> get ready => _initialization;
  bool get isReady => _isReady;
  SettlementMode get mode => _mode;
  List<Member> get people => List.unmodifiable(_people);
  List<Member> get drinkers => _people.where((member) => member.isDrinker).toList(growable: false);
  int get currentRoundNumber => _currentRoundNumber;
  String get currentRoundTitle => _currentRoundTitle;
  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<DrinkOrder> get drinkOrders => List.unmodifiable(_drinkOrders);
  List<Member> get currentRoundMembers => _people.where((member) => _currentRoundMembers.contains(member.name)).toList(growable: false);
  List<Member> get currentRoundExemptMembers =>
      _people.where((member) => _currentRoundExemptMembers.contains(member.name)).toList(growable: false);
  List<Member> get currentRoundChargeMembers =>
      currentRoundMembers.where((member) => !_currentRoundExemptMembers.contains(member.name)).toList(growable: false);
  List<Member> get currentRoundDrinkers => currentRoundChargeMembers.where((member) => member.isDrinker).toList(growable: false);
  bool get isAlcoholMeeting => _isAlcoholMeeting;
  Map<int, List<String>> get roundMembersByRound => _serializeRoundStateMap(_roundMembersByRound);
  Map<int, List<String>> get roundExemptMembersByRound => _serializeRoundStateMap(_roundExemptMembersByRound);
  Map<int, String> get roundTitlesByRound => Map<int, String>.unmodifiable(_roundTitlesByRound);
  String get selectedPayer => _selectedPayer;
  String get selectedDrinkPayer => _selectedDrinkPayer;
  String get selectedBeverageType => _selectedBeverageType;
  String get customBeverageName => _customBeverageName;
  String get organizerName => _organizerName;
  AdmissionPolicy get admissionPolicy => _admissionPolicy;
  AccountInfo get accountInfo => _accountInfo;
  Locale get locale => _locale;
  List<SettlementHistoryRecord> get history => List.unmodifiable(_history);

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

  List<String> get admissionRoleExcludedMembers {
    final excludedMembers = <String>{};
    final organizerName = _organizerName.trim();
    final accountHolderName = _accountInfo.holderName.trim();

    if (organizerName.isNotEmpty) {
      excludedMembers.add(organizerName);
    }

    if (accountHolderName.isNotEmpty) {
      excludedMembers.add(accountHolderName);
    }

    return memberNames.where(excludedMembers.contains).toList(growable: false);
  }

  List<String> get admissionApplicableMembers =>
      _admissionPolicy.applicableMembers(memberNames, additionalExcludedMembers: admissionRoleExcludedMembers);

  double get admissionTotalCost => _admissionPolicy.totalCost(memberNames, additionalExcludedMembers: admissionRoleExcludedMembers);

  Map<String, double> get balances {
    return applyAdmissionPolicy(
      expenses: effectiveExpenses,
      policy: _admissionPolicy,
      memberNames: memberNames,
      additionalExcludedMembers: admissionRoleExcludedMembers,
    );
  }

  List<Settlement> get settlements => generateSettlements(balances);
  Map<String, double> get participationFeeByMember {
    if (_effectiveExpenseTotal > 0) {
      return const {};
    }

    final dueMembers = admissionApplicableMembers;
    return {for (final member in dueMembers) member: _admissionPolicy.feeAmount};
  }

  double get totalSpent {
    final admissionTotal = admissionTotalCost;
    if (_effectiveExpenseTotal > 0) {
      return _effectiveExpenseTotal;
    }

    return admissionTotal;
  }

  int get activeEntryCount {
    return _expenses.length +
        (_isAlcoholMeeting ? _drinkOrders.length : 0) +
        (_admissionPolicy.enabled && _admissionPolicy.feeAmount > 0 ? 1 : 0);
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
    }

    _currentRoundMembers = nextMembers;
    _sanitizeSelections();
    _syncCurrentRoundSnapshot();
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
    _notifyAndPersist();
    return true;
  }

  void moveToNextRound() {
    _syncCurrentRoundSnapshot();
    _currentRoundNumber += 1;
    _currentRoundTitle = '';
    _currentRoundMembers = {...memberNames};
    _currentRoundExemptMembers = {..._currentRoundExemptMembers};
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

  void updateOrganizerName(String name) {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      return;
    }

    _organizerName = normalizedName;
    final excludedMembers = {..._admissionPolicy.excludedMembers, normalizedName}.toList()..sort();
    _admissionPolicy = _admissionPolicy.copyWith(excludedMembers: excludedMembers);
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

  void updateCurrentRoundTitle(String value) {
    _currentRoundTitle = value;
    _notifyAndPersist();
  }

  void toggleChargedMember(String name) {
    if (!_people.any((member) => member.name == name) ||
        admissionRoleExcludedMembers.contains(name) ||
        _admissionPolicy.excludedMembers.contains(name)) {
      return;
    }

    final chargedMembers = [..._admissionPolicy.chargedMembers];
    if (chargedMembers.contains(name)) {
      chargedMembers.remove(name);
    } else {
      chargedMembers.add(name);
    }

    chargedMembers.sort();
    _admissionPolicy = _admissionPolicy.copyWith(chargedMembers: chargedMembers);
    _notifyAndPersist();
  }

  bool addExpense({required String title, required double amount}) {
    final normalizedTitle = title.trim();
    final participants = currentRoundChargeMembers.map((member) => member.name).toList()..sort();
    final payer = _resolveExpensePayer();

    if (normalizedTitle.isEmpty || amount <= 0 || participants.isEmpty || payer.isEmpty) {
      return false;
    }

    _expenses = [
      ..._expenses,
      Expense(title: normalizedTitle, payer: payer, amount: amount, participants: participants, roundNumber: _currentRoundNumber),
    ];
    _notifyAndPersist();
    return true;
  }

  bool saveCurrentRoundExpenseAndMoveToNextRound(double amount) {
    if (amount <= 0) {
      return false;
    }

    final resolvedTitle = _currentRoundTitle.trim().isEmpty ? '${_currentRoundNumber}차' : _currentRoundTitle.trim();
    final saved = addExpense(title: resolvedTitle, amount: amount);
    if (!saved) {
      return false;
    }

    _roundTitlesByRound = {..._roundTitlesByRound, _currentRoundNumber: resolvedTitle};
    moveToNextRound();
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

    _drinkOrders = [
      ..._drinkOrders,
      DrinkOrder(
        beverageType: beverageName,
        quantity: quantity,
        unitPrice: unitPrice,
        payer: _selectedDrinkPayer,
        participants: participants,
        roundNumber: _currentRoundNumber,
      ),
    ];
    if (_selectedBeverageType == 'custom') {
      _customBeverageName = '';
    }
    _notifyAndPersist();
    return true;
  }

  void updateAccountInfo({String? holderName, String? bankName, String? accountNumber}) {
    _accountInfo = _accountInfo.copyWith(holderName: holderName, bankName: bankName, accountNumber: accountNumber);
    _notifyAndPersist();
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
      roundTitlesByRound: roundTitlesByRound,
      accountInfo: _accountInfo,
      totalSpent: totalSpent,
    );

    _history = [record, ..._history];
    _resetCurrentDraft();
    notifyListeners();
    await _persist();
    return true;
  }

  Future<bool> clearCurrentSession() async {
    if (_people.isEmpty && _expenses.isEmpty && _drinkOrders.isEmpty && !_accountInfo.isComplete) {
      return false;
    }

    _resetCurrentDraft();
    notifyListeners();
    await _persist();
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
      await _persist();
    }

    _isReady = true;
    notifyListeners();
  }

  void _notifyAndPersist() {
    notifyListeners();
    unawaited(_persist());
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
    _currentRoundTitle = draft['currentRoundTitle']?.toString() ?? '';
    _currentRoundMembers = {...(draft['currentRoundMembers'] as List<dynamic>? ?? const []).map((item) => item.toString())};
    _currentRoundExemptMembers = {...(draft['currentRoundExemptMembers'] as List<dynamic>? ?? const []).map((item) => item.toString())};
    _isAlcoholMeeting = draft['isAlcoholMeeting'] as bool? ?? false;
    _roundMembersByRound = _parseRoundStateMap(draft['roundMembersByRound'] as Map?);
    _roundExemptMembersByRound = _parseRoundStateMap(draft['roundExemptMembersByRound'] as Map?);
    _roundTitlesByRound = _parseRoundTitleMap(draft['roundTitlesByRound'] as Map?);
    _selectedPayer = draft['selectedPayer']?.toString() ?? '';
    _selectedDrinkPayer = draft['selectedDrinkPayer']?.toString() ?? '';
    _selectedBeverageType = draft['selectedBeverageType']?.toString() ?? 'soju';
    _customBeverageName = draft['customBeverageName']?.toString() ?? '';
    _organizerName = draft['organizerName']?.toString() ?? '';
    _admissionPolicy = AdmissionPolicy.fromJson(Map<String, dynamic>.from(draft['admissionPolicy'] as Map? ?? const <String, dynamic>{}));
    if (_organizerName.isNotEmpty && !_admissionPolicy.excludedMembers.contains(_organizerName)) {
      _admissionPolicy = _admissionPolicy.copyWith(excludedMembers: [..._admissionPolicy.excludedMembers, _organizerName]..sort());
    }
    _accountInfo = AccountInfo.fromJson(Map<String, dynamic>.from(draft['accountInfo'] as Map? ?? const <String, dynamic>{}));
    _sanitizeSelections();
  }

  Map<String, dynamic> _draftToJson() {
    return {
      'mode': _mode.name,
      'people': _people.map((member) => member.toJson()).toList(),
      'expenses': _expenses.map((expense) => expense.toJson()).toList(),
      'drinkOrders': _drinkOrders.map((order) => order.toJson()).toList(),
      'currentRoundNumber': _currentRoundNumber,
      'currentRoundTitle': _currentRoundTitle,
      'currentRoundMembers': _currentRoundMembers.toList()..sort(),
      'currentRoundExemptMembers': _currentRoundExemptMembers.toList()..sort(),
      'isAlcoholMeeting': _isAlcoholMeeting,
      'roundMembersByRound': roundMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundExemptMembersByRound': roundExemptMembersByRound.map((key, value) => MapEntry(key.toString(), value)),
      'roundTitlesByRound': roundTitlesByRound.map((key, value) => MapEntry(key.toString(), value)),
      'selectedParticipants': memberNames,
      'selectedPayer': _selectedPayer,
      'selectedDrinkPayer': _selectedDrinkPayer,
      'selectedBeverageType': _selectedBeverageType,
      'customBeverageName': _customBeverageName,
      'organizerName': _organizerName,
      'admissionPolicy': _admissionPolicy.toJson(),
      'accountInfo': _accountInfo.toJson(),
    };
  }

  void _resetCurrentDraft() {
    _mode = SettlementMode.equal;
    _people = const [];
    _expenses = const [];
    _drinkOrders = const [];
    _currentRoundNumber = 1;
    _currentRoundTitle = '';
    _currentRoundMembers = const {};
    _currentRoundExemptMembers = const {};
    _isAlcoholMeeting = false;
    _roundMembersByRound = const {};
    _roundExemptMembersByRound = const {};
    _roundTitlesByRound = const {};
    _selectedPayer = '';
    _selectedDrinkPayer = '';
    _selectedBeverageType = 'soju';
    _customBeverageName = '';
    _organizerName = '';
    _admissionPolicy = const AdmissionPolicy();
    _accountInfo = const AccountInfo();
  }

  void _sanitizeSelections() {
    final validNames = memberNames.toSet();
    final normalizedParticipants = [...validNames]..sort();
    _currentRoundMembers = {..._currentRoundMembers.where(validNames.contains)};
    if (_currentRoundMembers.isEmpty && validNames.isNotEmpty) {
      _currentRoundMembers = {...validNames};
    }
    _currentRoundExemptMembers = {
      ..._currentRoundExemptMembers.where((member) => validNames.contains(member) && _currentRoundMembers.contains(member)),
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

    final validChargedMembers =
        _admissionPolicy.chargedMembers.where((member) => validNames.contains(member) && member != _organizerName).toList()..sort();
    final validExcludedMembers =
        {..._admissionPolicy.excludedMembers.where(validNames.contains), if (_organizerName.isNotEmpty) _organizerName}.toList()..sort();

    _admissionPolicy = _admissionPolicy.copyWith(chargedMembers: validChargedMembers, excludedMembers: validExcludedMembers);
    _syncCurrentRoundSnapshot();
  }

  Map<String, dynamic> _defaultDraftState() {
    return {
      'mode': SettlementMode.equal.name,
      'people': const <Map<String, dynamic>>[],
      'expenses': const <Map<String, dynamic>>[],
      'drinkOrders': const <Map<String, dynamic>>[],
      'currentRoundNumber': 1,
      'currentRoundTitle': '',
      'currentRoundMembers': const <String>[],
      'currentRoundExemptMembers': const [],
      'isAlcoholMeeting': false,
      'roundMembersByRound': const <String, List<String>>{},
      'roundExemptMembersByRound': const <String, List<String>>{},
      'roundTitlesByRound': const <String, String>{},
      'selectedParticipants': const <String>[],
      'selectedPayer': '',
      'selectedDrinkPayer': '',
      'selectedBeverageType': 'soju',
      'customBeverageName': '',
      'organizerName': '',
      'admissionPolicy': const AdmissionPolicy().toJson(),
      'accountInfo': const AccountInfo().toJson(),
      'locale': 'ko',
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
    final trimmedTitle = _currentRoundTitle.trim();
    if (trimmedTitle.isEmpty) {
      _roundTitlesByRound = {..._roundTitlesByRound}..remove(_currentRoundNumber);
    } else {
      _roundTitlesByRound = {..._roundTitlesByRound, _currentRoundNumber: trimmedTitle};
    }
  }

  String _resolveExpensePayer() {
    if (currentRoundChargeMembers.any((member) => member.name == _selectedPayer)) {
      return _selectedPayer;
    }

    if (currentRoundChargeMembers.isNotEmpty) {
      return currentRoundChargeMembers.first.name;
    }

    return '';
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

  Map<int, String> _parseRoundTitleMap(Map? json) {
    if (json == null) {
      return const <int, String>{};
    }

    return json.map((key, value) => MapEntry(int.tryParse(key.toString()) ?? 1, value.toString()));
  }
}
