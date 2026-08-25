import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import 'section_card.dart';

class SessionActionCard extends StatelessWidget {
  const SessionActionCard({required this.onDeleteAndExit, super.key});

  final Future<void> Function() onDeleteAndExit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('actionsTitle'),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          onPressed: onDeleteAndExit,
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text(l10n.text('deleteMeetingAndExitButton')),
        ),
      ),
    );
  }
}
