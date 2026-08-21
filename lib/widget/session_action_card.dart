import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import 'section_card.dart';

class SessionActionCard extends StatelessWidget {
  const SessionActionCard({required this.onSaveAndReset, required this.onClearCurrent, required this.onDestroyAndReturn, super.key});

  final Future<void> Function() onSaveAndReset;
  final Future<void> Function() onClearCurrent;
  final Future<void> Function() onDestroyAndReturn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('actionsTitle'),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onSaveAndReset,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(l10n.text('saveAndResetButton')),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onClearCurrent,
              icon: const Icon(Icons.delete_sweep_rounded),
              label: Text(l10n.text('clearCurrentButton')),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: onDestroyAndReturn,
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(l10n.text('destroyAndReturnButton')),
            ),
          ),
        ],
      ),
    );
  }
}
