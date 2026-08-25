import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/drink_order.dart';
import '../model/expense.dart';
import '../model/member.dart';
import '../util/beverage_util.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class RoundSectionCard extends StatefulWidget {
  const RoundSectionCard({
    required this.roundNumber,
    required this.people,
    required this.roundMembersByRound,
    required this.roundExemptMembersByRound,
    required this.onToggleMember,
    required this.onToggleExemptMember,
    required this.onNextRound,
    required this.expenses,
    required this.drinkOrders,
    required this.includeDrinkOrders,
    required this.roundMemberCandidates,
    required this.onUpdateExpense,
    required this.onUpdateDrinkOrder,
    required this.onDeleteDrinkOrder,
    required this.expenseTitleController,
    required this.amountController,
    required this.isAlcoholMeeting,
    required this.drinkCountController,
    required this.drinkPriceController,
    required this.customBeverageController,
    required this.selectedBeverageType,
    required this.isDrinkerAware,
    required this.onBeverageTypeChanged,
    required this.onCustomBeverageChanged,
    required this.onAddDrinkOrder,
    required this.roundMemo,
    required this.onUpdateRoundMemo,
    required this.admissionFeeEnabled,
    required this.feeAmount,
    required this.roundChargedMembersByRound,
    required this.onToggleChargedMember,
    super.key,
  });

  final int roundNumber;
  final List<Member> people;
  final Map<int, List<String>> roundMembersByRound;
  final Map<int, List<String>> roundExemptMembersByRound;
  final void Function(int round, String name) onToggleMember;
  final void Function(int round, String name) onToggleExemptMember;
  final VoidCallback onNextRound;
  final List<Expense> expenses;
  final List<DrinkOrder> drinkOrders;
  final bool includeDrinkOrders;
  final List<String> Function(int roundNumber) roundMemberCandidates;
  final void Function(Expense original, double amount, List<String> participants) onUpdateExpense;
  final void Function(DrinkOrder original, int quantity, double unitPrice, List<String> participants) onUpdateDrinkOrder;
  final ValueChanged<DrinkOrder> onDeleteDrinkOrder;
  final TextEditingController expenseTitleController;
  final TextEditingController amountController;
  final bool isAlcoholMeeting;
  final TextEditingController drinkCountController;
  final TextEditingController drinkPriceController;
  final TextEditingController customBeverageController;
  final String selectedBeverageType;
  final bool isDrinkerAware;
  final ValueChanged<String> onBeverageTypeChanged;
  final ValueChanged<String> onCustomBeverageChanged;
  final ValueChanged<int> onAddDrinkOrder;
  final String Function(int roundNumber) roundMemo;
  final void Function(int roundNumber, String memo) onUpdateRoundMemo;
  final bool admissionFeeEnabled;
  final double feeAmount;
  final Map<int, List<String>> roundChargedMembersByRound;
  final void Function(int round, String name) onToggleChargedMember;

  @override
  State<RoundSectionCard> createState() => _RoundSectionCardState();
}

class _RoundSectionCardState extends State<RoundSectionCard> {
  late int _viewedRound = widget.roundNumber;
  late final TextEditingController _memoController = TextEditingController(text: widget.roundMemo(_viewedRound));

  @override
  void dispose() {
    _memoController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RoundSectionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundNumber != widget.roundNumber && _viewedRound == oldWidget.roundNumber) {
      _viewedRound = widget.roundNumber;
    }
  }

  void _syncMemoController() {
    final memo = widget.roundMemo(_viewedRound);
    if (_memoController.text == memo) {
      return;
    }

    _memoController.value = _memoController.value.copyWith(
      text: memo,
      selection: TextSelection.collapsed(offset: memo.length),
      composing: TextRange.empty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    _syncMemoController();

    return SectionCard(
      title: l10n.text('roundSectionTitle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(widget.roundNumber, (index) {
              final round = index + 1;
              return ChoiceChip(
                label: Text(l10n.format('roundLabel', {'round': round.toString()})),
                selected: _viewedRound == round,
                onSelected: (_) => setState(() => _viewedRound = round),
              );
            }),
          ),
          const SizedBox(height: 12),
          _buildRoundBody(l10n, _viewedRound),
        ],
      ),
    );
  }

  Widget _buildRoundBody(AppLocalizations l10n, int round) {
    final isCurrentRound = round == widget.roundNumber;
    final roundMemberNames = (widget.roundMembersByRound[round] ?? const <String>[]).toSet();
    final roundMembers = widget.people.where((member) => roundMemberNames.contains(member.name)).toList();
    final exemptNames = (widget.roundExemptMembersByRound[round] ?? const <String>[]).toSet();
    final exemptMembers = roundMembers.where((member) => exemptNames.contains(member.name)).toList();
    final chargedNames = (widget.roundChargedMembersByRound[round] ?? const <String>[]).toSet();
    final chargedMembers = roundMembers.where((member) => chargedNames.contains(member.name)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.format('roundLabel', {'round': round.toString()}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          l10n.format('roundMembersSummaryLabel', {
            'members': roundMembers.isEmpty ? '-' : roundMembers.map((member) => member.name).join(', '),
          }),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.format('roundExemptSummaryLabel', {
            'members': exemptMembers.isEmpty ? '-' : exemptMembers.map((member) => member.name).join(', '),
          }),
        ),
        const SizedBox(height: 16),
        _buildMemoField(l10n),
        const SizedBox(height: 12),
        if (widget.people.isEmpty)
          Text(l10n.text('addMembersFirst'))
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.text('roundMembersLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    widget.people.map((member) {
                      final isSelected = roundMembers.any((selected) => selected.name == member.name);
                      return FilterChip(
                        selected: isSelected,
                        onSelected: (_) => widget.onToggleMember(round, member.name),
                        label: Text(member.name),
                      );
                    }).toList(),
              ),
              const SizedBox(height: 12),
              Text(l10n.text('roundExemptMembersLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    roundMembers.map((member) {
                      final isExempt = exemptMembers.any((exemptMember) => exemptMember.name == member.name);
                      return FilterChip(
                        selected: isExempt,
                        onSelected: (_) => widget.onToggleExemptMember(round, member.name),
                        label: Text(member.name),
                      );
                    }).toList(),
              ),
              if (widget.admissionFeeEnabled) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.format('chargedMembersRoundLabel', {
                    'round': l10n.format('roundLabel', {'round': round.toString()}),
                  }),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      roundMembers.map((member) {
                        final isCharged = chargedMembers.any((charged) => charged.name == member.name);
                        return FilterChip(
                          selected: isCharged,
                          onSelected: (_) => widget.onToggleChargedMember(round, member.name),
                          label: Text(member.name),
                        );
                      }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.format('participationPreviewLabel', {
                    'members': chargedMembers.isEmpty ? '-' : chargedMembers.map((member) => member.name).join(', '),
                    'total': formatCurrency(widget.feeAmount * chargedMembers.length),
                  }),
                ),
              ],
            ],
          ),
        const SizedBox(height: 16),
        if (isCurrentRound) ..._buildCurrentRoundEntryFields(l10n) else ..._buildPastRoundEntries(l10n, round),
      ],
    );
  }

  List<Widget> _buildCurrentRoundEntryFields(AppLocalizations l10n) {
    final currentRoundDrinkOrders = widget.drinkOrders.where((order) => order.roundNumber == widget.roundNumber).toList();
    final candidates = widget.roundMemberCandidates(widget.roundNumber);

    return [
      Text(l10n.text('sharedExpenseTitle'), style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextField(controller: widget.expenseTitleController, decoration: InputDecoration(labelText: l10n.text('expenseNameLabel'))),
      const SizedBox(height: 12),
      TextField(
        controller: widget.amountController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: const [ThousandsSeparatorInputFormatter()],
        decoration: InputDecoration(labelText: l10n.text('amountLabel')),
      ),
      if (widget.isAlcoholMeeting) ...[
        ..._buildDrinkOrderFields(l10n, widget.roundNumber),
        if (currentRoundDrinkOrders.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(l10n.text('currentRoundDrinkOrdersLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
          ...currentRoundDrinkOrders.map(
            (order) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.liquor_rounded),
              title: Text(beverageTypeLabel(l10n, order.beverageType)),
              subtitle: Text('${order.quantity}${l10n.text('countUnit')} · ${formatCurrency(order.unitPrice)}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatCurrency(order.totalPrice)),
                  IconButton(
                    tooltip: l10n.text('deleteDrinkOrderButton'),
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => widget.onDeleteDrinkOrder(order),
                  ),
                ],
              ),
              onTap: () => _showEditDrinkOrderDialog(l10n, order, candidates),
            ),
          ),
        ],
      ],
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton.icon(
          onPressed: widget.people.isEmpty ? null : widget.onNextRound,
          icon: const Icon(Icons.skip_next_rounded),
          label: Text(l10n.text('nextRoundButton')),
        ),
      ),
    ];
  }

  List<Widget> _buildDrinkOrderFields(AppLocalizations l10n, int round) {
    return [
      const SizedBox(height: 16),
      Text(l10n.text('drinkOrderTitle'), style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: widget.selectedBeverageType,
        decoration: InputDecoration(labelText: l10n.text('beverageTypeLabel')),
        items: beverageTypes.map((type) => DropdownMenuItem(value: type, child: Text(beverageTypeLabel(l10n, type)))).toList(),
        onChanged: (value) {
          if (value != null) widget.onBeverageTypeChanged(value);
        },
      ),
      if (isCustomBeverageType(widget.selectedBeverageType)) ...[
        const SizedBox(height: 12),
        TextField(
          controller: widget.customBeverageController,
          onChanged: widget.onCustomBeverageChanged,
          decoration: InputDecoration(labelText: l10n.text('customBeverageLabel'), hintText: l10n.text('customBeverageHint')),
        ),
      ],
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.drinkCountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.text('bottleCountLabel')),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: widget.drinkPriceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [ThousandsSeparatorInputFormatter()],
              decoration: InputDecoration(labelText: l10n.text('unitPriceLabel')),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: () => widget.onAddDrinkOrder(round),
        icon: const Icon(Icons.liquor_rounded),
        label: Text(l10n.text('addDrinkOrderButton')),
      ),
    ];
  }

  Widget _buildMemoField(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.text('roundMemoLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: _memoController,
          maxLines: 3,
          decoration: InputDecoration(hintText: l10n.text('roundMemoHint'), border: const OutlineInputBorder()),
          onChanged: (value) => widget.onUpdateRoundMemo(_viewedRound, value),
        ),
      ],
    );
  }

  List<Widget> _buildPastRoundEntries(AppLocalizations l10n, int round) {
    final roundExpenses = widget.expenses.where((expense) => expense.roundNumber == round).toList();
    final roundDrinkOrders =
        widget.includeDrinkOrders ? widget.drinkOrders.where((order) => order.roundNumber == round).toList() : const <DrinkOrder>[];
    final candidates = widget.roundMemberCandidates(round);

    return [
      if (widget.isAlcoholMeeting) ..._buildDrinkOrderFields(l10n, round),
      if (roundExpenses.isEmpty && roundDrinkOrders.isEmpty && !widget.isAlcoholMeeting) Text(l10n.text('noEntriesForRound')),
      ...roundExpenses.map(
        (expense) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.receipt_long_rounded),
          title: Text(expense.title),
          subtitle: Text('${expense.payer} · ${formatCurrency(expense.amount)}'),
          trailing: const Icon(Icons.edit_rounded),
          onTap: () => _showEditExpenseDialog(l10n, expense, candidates),
        ),
      ),
      ...roundDrinkOrders.map(
        (order) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.liquor_rounded),
          title: Text(beverageTypeLabel(l10n, order.beverageType)),
          subtitle: Text('${order.payer} · ${formatCurrency(order.totalPrice)}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.edit_rounded),
              IconButton(
                tooltip: l10n.text('deleteDrinkOrderButton'),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => widget.onDeleteDrinkOrder(order),
              ),
            ],
          ),
          onTap: () => _showEditDrinkOrderDialog(l10n, order, candidates),
        ),
      ),
    ];
  }

  Future<void> _showEditExpenseDialog(AppLocalizations l10n, Expense expense, List<String> candidates) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _ExpenseEditDialog(
          expense: expense,
          candidates: candidates,
          onSave: (amount, participants) => widget.onUpdateExpense(expense, amount, participants),
        );
      },
    );
  }

  Future<void> _showEditDrinkOrderDialog(AppLocalizations l10n, DrinkOrder order, List<String> candidates) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _DrinkOrderEditDialog(
          order: order,
          candidates: candidates,
          onSave: (quantity, unitPrice, participants) => widget.onUpdateDrinkOrder(order, quantity, unitPrice, participants),
        );
      },
    );
  }
}

// Owns its own controllers so they're disposed exactly when the dialog route is actually removed (avoids using a disposed controller mid-exit-transition).
class _ExpenseEditDialog extends StatefulWidget {
  const _ExpenseEditDialog({required this.expense, required this.candidates, required this.onSave});

  final Expense expense;
  final List<String> candidates;
  final void Function(double amount, List<String> participants) onSave;

  @override
  State<_ExpenseEditDialog> createState() => _ExpenseEditDialogState();
}

class _ExpenseEditDialogState extends State<_ExpenseEditDialog> {
  late final TextEditingController _amountController = TextEditingController(text: formatAmount(widget.expense.amount));
  late final Set<String> _selectedParticipants = {...widget.expense.participants};

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      title: Text(l10n.text('editExpenseTitle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.expense.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [ThousandsSeparatorInputFormatter()],
              decoration: InputDecoration(labelText: l10n.text('amountLabel')),
            ),
            const SizedBox(height: 12),
            Text(l10n.text('participantsLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  widget.candidates.map((name) {
                    final isSelected = _selectedParticipants.contains(name);
                    return FilterChip(
                      selected: isSelected,
                      label: Text(name),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedParticipants.add(name);
                          } else if (_selectedParticipants.length > 1) {
                            _selectedParticipants.remove(name);
                          }
                        });
                      },
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.text('cancelButton'))),
        FilledButton(
          onPressed: () {
            final amount = parseAmount(_amountController.text);
            if (amount == null || amount <= 0 || _selectedParticipants.isEmpty) {
              return;
            }

            widget.onSave(amount, _selectedParticipants.toList());
            Navigator.of(context).pop();
          },
          child: Text(l10n.text('saveButton')),
        ),
      ],
    );
  }
}

class _DrinkOrderEditDialog extends StatefulWidget {
  const _DrinkOrderEditDialog({required this.order, required this.candidates, required this.onSave});

  final DrinkOrder order;
  final List<String> candidates;
  final void Function(int quantity, double unitPrice, List<String> participants) onSave;

  @override
  State<_DrinkOrderEditDialog> createState() => _DrinkOrderEditDialogState();
}

class _DrinkOrderEditDialogState extends State<_DrinkOrderEditDialog> {
  late final TextEditingController _quantityController = TextEditingController(text: widget.order.quantity.toString());
  late final TextEditingController _unitPriceController = TextEditingController(text: formatAmount(widget.order.unitPrice));
  late final Set<String> _selectedParticipants = {...widget.order.participants};

  @override
  void dispose() {
    _quantityController.dispose();
    _unitPriceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      title: Text(l10n.text('editDrinkOrderTitle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(beverageTypeLabel(l10n, widget.order.beverageType), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.text('bottleCountLabel')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _unitPriceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [ThousandsSeparatorInputFormatter()],
              decoration: InputDecoration(labelText: l10n.text('unitPriceLabel')),
            ),
            const SizedBox(height: 12),
            Text(l10n.text('participantsLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  widget.candidates.map((name) {
                    final isSelected = _selectedParticipants.contains(name);
                    return FilterChip(
                      selected: isSelected,
                      label: Text(name),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedParticipants.add(name);
                          } else if (_selectedParticipants.length > 1) {
                            _selectedParticipants.remove(name);
                          }
                        });
                      },
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.text('cancelButton'))),
        FilledButton(
          onPressed: () {
            final quantity = int.tryParse(_quantityController.text);
            final unitPrice = parseAmount(_unitPriceController.text);
            if (quantity == null || quantity <= 0 || unitPrice == null || unitPrice <= 0 || _selectedParticipants.isEmpty) {
              return;
            }

            widget.onSave(quantity, unitPrice, _selectedParticipants.toList());
            Navigator.of(context).pop();
          },
          child: Text(l10n.text('saveButton')),
        ),
      ],
    );
  }
}
