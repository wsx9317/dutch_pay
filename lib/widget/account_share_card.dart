import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('shareTitle'),
      child: Column(
        children: [
          TextField(
            controller: holderController,
            onChanged: onHolderChanged,
            decoration: InputDecoration(
              labelText: l10n.text('holderNameLabel'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: bankController,
            onChanged: onBankChanged,
            decoration: InputDecoration(
              labelText: l10n.text('bankNameLabel'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: accountController,
            onChanged: onAccountChanged,
            decoration: InputDecoration(
              labelText: l10n.text('accountNumberLabel'),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onShare,
              icon: const Icon(Icons.share_rounded),
              label: Text(l10n.text('shareButton')),
            ),
          ),
        ],
      ),
    );
  }
}
