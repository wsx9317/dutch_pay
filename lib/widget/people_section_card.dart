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
    required this.onRenameMember,
    super.key,
  });

  final TextEditingController controller;
  final List<Member> people;
  final bool isAlcoholMeeting;
  final bool isNewMemberDrinker;
  final ValueChanged<bool> onNewMemberDrinkerChanged;
  final VoidCallback onAddPerson;
  final ValueChanged<String> onToggleMemberDrinker;
  final bool Function(String oldName, String newName) onRenameMember;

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
                          if (isAlcoholMeeting)
                            Switch.adaptive(value: member.isDrinker, onChanged: (_) => onToggleMemberDrinker(member.name)),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: l10n.text('editMemberTitle'),
                            onPressed: () => _showRenameDialog(context, member.name),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _showRenameDialog(BuildContext context, String oldName) async {
    final l10n = context.l10n;
    var draftName = oldName;
    final newName = await showDialog<String>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(l10n.text('editMemberTitle')),
            // TextFormField owns and safely disposes its internal controller.
            // Do not create or dispose a controller manually inside this dialog.
            content: TextFormField(
              initialValue: oldName,
              autofocus: true,
              onChanged: (value) => draftName = value,
              onFieldSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.text('cancelButton'))),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, draftName.trim()), child: Text(l10n.text('saveButton'))),
            ],
          ),
    );
    if (newName == null || newName.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) onRenameMember(oldName, newName);
    });
  }
}
