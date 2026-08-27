import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/app_localizations.dart';
import 'section_card.dart';

class AccountShareCard extends StatelessWidget {
  const AccountShareCard({
    required this.holderController,
    required this.bankController,
    required this.accountController,
    required this.onHolderChanged,
    required this.onBankChanged,
    required this.onAccountChanged,
    required this.onShare,
    super.key,
  });

  final TextEditingController holderController;
  final TextEditingController bankController;
  final TextEditingController accountController;
  final ValueChanged<String> onHolderChanged;
  final ValueChanged<String> onBankChanged;
  final ValueChanged<String> onAccountChanged;
  final Future<void> Function() onShare;

  static const List<String> _banks = ['국민', '신한', '하나', '농협', '수협', '카카오', '토스'];

  Future<void> _showBankPicker(BuildContext context) async {
    final savedIndex = _banks.indexOf(bankController.text);
    var selectedIndex = savedIndex >= 0 ? savedIndex : 0;

    final pickerController = FixedExtentScrollController(initialItem: selectedIndex);
    final l10n = context.l10n;
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (popupContext) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: 300,
            width: double.infinity,
            child: Scaffold(
              backgroundColor: CupertinoColors.systemBackground.resolveFrom(popupContext),
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    SizedBox(
                      height: 52,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: CupertinoButton(
                              onPressed: () => Navigator.of(popupContext).pop(),
                              child: Text(l10n.text('cancelButton')),
                            ),
                          ),
                          Text(
                            l10n.text('selectBankTitle'),
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: CupertinoColors.label),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: CupertinoButton(
                              onPressed: () {
                                onBankChanged(_banks[selectedIndex]);
                                Navigator.of(popupContext).pop();
                              },
                              child: Text(l10n.text('doneButton')),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: pickerController,
                        itemExtent: 44,
                        onSelectedItemChanged: (index) {
                          selectedIndex = index;
                        },
                        children: _banks.map((bank) => Center(child: Text(bank, style: const TextStyle(fontSize: 18)))).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    pickerController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasBank = bankController.text.isNotEmpty;

    return SectionCard(
      title: l10n.text('shareTitle'),
      child: Column(
        children: [
          TextField(
            controller: holderController,
            onChanged: onHolderChanged,
            decoration: InputDecoration(labelText: l10n.text('holderNameLabel')),
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () => _showBankPicker(context),
            child: InputDecorator(
              decoration: InputDecoration(labelText: l10n.text('bankNameLabel'), suffixIcon: const Icon(Icons.unfold_more_rounded)),
              child: Text(
                hasBank ? bankController.text : l10n.text('selectBankTitle'),
                style: TextStyle(color: hasBank ? null : Theme.of(context).hintColor),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: accountController,
            onChanged: onAccountChanged,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: l10n.text('accountNumberLabel')),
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
}
