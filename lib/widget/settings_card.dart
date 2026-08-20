import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/settlement_mode.dart';
import 'section_card.dart';

class SettingsCard extends StatelessWidget {
  const SettingsCard({
    required this.isAlcoholMeeting,
    required this.mode,
    required this.onAlcoholMeetingChanged,
    required this.onModeChanged,
    super.key,
  });

  final bool isAlcoholMeeting;
  final SettlementMode mode;
  final ValueChanged<bool> onAlcoholMeetingChanged;
  final ValueChanged<SettlementMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('settingsTitle'),
      child: Column(
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.text('alcoholMeetingEnabled')),
            subtitle: Text(l10n.text('alcoholMeetingDescription')),
            value: isAlcoholMeeting,
            onChanged: onAlcoholMeetingChanged,
          ),
          if (isAlcoholMeeting) ...[
          RadioListTile<SettlementMode>(
            contentPadding: EdgeInsets.zero,
            value: SettlementMode.equal,
            groupValue: mode,
            onChanged: (value) {
              if (value != null) {
                onModeChanged(value);
              }
            },
            title: Text(l10n.text('modeEqualTitle')),
            subtitle: Text(l10n.text('modeEqualDescription')),
          ),
          RadioListTile<SettlementMode>(
            contentPadding: EdgeInsets.zero,
            value: SettlementMode.drinkerAware,
            groupValue: mode,
            onChanged: (value) {
              if (value != null) {
                onModeChanged(value);
              }
            },
            title: Text(l10n.text('modeDrinkerTitle')),
            subtitle: Text(l10n.text('modeDrinkerDescription')),
          ),
          ],
        ],
      ),
    );
  }
}
