import 'package:flutter/material.dart';

import '../common/app_colors.dart';
import '../common/app_localizations.dart';
import '../model/member.dart';
import 'section_card.dart';

class PeopleSectionCard extends StatelessWidget {
  const PeopleSectionCard({
    required this.controller,
    required this.people,
    required this.isAlcoholMeeting,
    required this.isNewMemberDrinker,
    required this.onNewMemberDrinkerChanged,
    required this.onAddPerson,
    required this.onToggleMemberDrinker,
    required this.onRenamePerson,
    super.key,
  });

  final TextEditingController controller;
  final List<Member> people;
  final bool isAlcoholMeeting;
  final bool isNewMemberDrinker;
  final ValueChanged<bool> onNewMemberDrinkerChanged;
  final VoidCallback onAddPerson;
  final ValueChanged<String> onToggleMemberDrinker;
  final bool Function(String oldName, String newName) onRenamePerson;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('addPersonTitle'),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: TextField(controller: controller, decoration: InputDecoration(hintText: l10n.text('nameHint')))),
              const SizedBox(width: 12),
              FilledButton(onPressed: onAddPerson, child: Text(l10n.text('addButton'))),
            ],
          ),
          if (isAlcoholMeeting) ...[
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.text('newMemberDrinkToggle')),
              subtitle: Text(isNewMemberDrinker ? l10n.text('memberTypeDrinker') : l10n.text('memberTypeNonDrinker')),
              value: isNewMemberDrinker,
              onChanged: onNewMemberDrinkerChanged,
            ),
            const SizedBox(height: 8),
          ],
          if (people.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(l10n.text('addMembersFirst'), style: const TextStyle(color: AppColors.textSecondary)),
            )
          else
            Column(
              children:
                  people.map((member) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(member.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle:
                          isAlcoholMeeting
                              ? Text(member.isDrinker ? l10n.text('memberTypeDrinker') : l10n.text('memberTypeNonDrinker'))
                              : null,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.text('editMemberNameButton'),
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showRenameDialog(context, l10n, member.name),
                          ),
                          if (isAlcoholMeeting)
                            Switch.adaptive(value: member.isDrinker, onChanged: (_) => onToggleMemberDrinker(member.name)),
                        ],
                      ),
                    );
                  }).toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _showRenameDialog(BuildContext context, AppLocalizations l10n, String oldName) async {
    var nextName = oldName;
    var hasError = false;

    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => StatefulBuilder(
            builder:
                (dialogContext, setDialogState) => AlertDialog(
                  title: Text(l10n.text('editMemberNameTitle')),
                  content: TextFormField(
                    initialValue: oldName,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onChanged: (value) {
                      nextName = value;
                      if (hasError) {
                        setDialogState(() => hasError = false);
                      }
                    },
                    onFieldSubmitted: (_) {
                      if (onRenamePerson(oldName, nextName)) {
                        Navigator.of(dialogContext).pop();
                      } else {
                        setDialogState(() => hasError = true);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: l10n.text('nameHint'),
                      errorText: hasError ? l10n.text('invalidMemberName') : null,
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(l10n.text('cancelButton'))),
                    FilledButton(
                      onPressed: () {
                        if (onRenamePerson(oldName, nextName)) {
                          Navigator.of(dialogContext).pop();
                        } else {
                          setDialogState(() => hasError = true);
                        }
                      },
                      child: Text(l10n.text('saveButton')),
                    ),
                  ],
                ),
          ),
    );
  }
}
