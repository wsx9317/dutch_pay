import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import '../common/app_localizations.dart';
import 'section_card.dart';

class AccountShareCard extends StatelessWidget {
  const AccountShareCard({
    required this.holderController,
    required this.selectedBank,
    required this.accountController,
    required this.onHolderChanged,
    required this.onBankChanged,
    required this.onAccountChanged,
    required this.onShare,
    super.key,
  });

  final TextEditingController holderController;
  final String selectedBank;
  final TextEditingController accountController;
  final ValueChanged<String> onHolderChanged;
  final ValueChanged<String> onBankChanged;
  final ValueChanged<String> onAccountChanged;
  final Future<void> Function() onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final banks = <String>['국민', '신한', '하나', '농협', '수협', '새마을', '카카오', '토스'];
    if (selectedBank.isNotEmpty && !banks.contains(selectedBank)) {
      banks.add(selectedBank);
    }

    return SectionCard(
      title: l10n.text('shareTitle'),
      child: Column(
        children: [
          TextField(
            controller: holderController,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.text('holderNameLabel')),
            onChanged: onHolderChanged,
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showBankPicker(context, l10n, banks),
            child: InputDecorator(
              decoration: InputDecoration(labelText: l10n.text('bankNameLabel')),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedBank.isEmpty ? l10n.text('bankSelectHint') : selectedBank,
                      style: selectedBank.isEmpty ? TextStyle(color: Theme.of(context).hintColor) : null,
                    ),
                  ),
                  const Icon(Icons.unfold_more_rounded),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: accountController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: l10n.text('accountNumberLabel')),
            onChanged: onAccountChanged,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(onPressed: onShare, icon: const Icon(Icons.share_rounded), label: Text(l10n.text('shareButton'))),
          ),
        ],
      ),
    );
  }

  Future<void> _showBankPicker(BuildContext context, AppLocalizations l10n, List<String> banks) async {
    var selectedIndex = selectedBank.isEmpty ? 0 : banks.indexOf(selectedBank);
    if (selectedIndex < 0) {
      selectedIndex = 0;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (sheetContext) => SafeArea(
            child: SizedBox(
              height: 300,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                    child: Row(
                      children: [
                        Text(l10n.text('bankNameLabel'), style: Theme.of(context).textTheme.titleMedium),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            onBankChanged(banks[selectedIndex]);
                            Navigator.of(sheetContext).pop();
                          },
                          child: Text(l10n.text('saveButton')),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: CupertinoPicker(
                      itemExtent: 48,
                      scrollController: FixedExtentScrollController(initialItem: selectedIndex),
                      onSelectedItemChanged: (index) => selectedIndex = index,
                      children: banks.map((bank) => Center(child: Text(bank))).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
