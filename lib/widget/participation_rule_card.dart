import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/admission_policy.dart';
import '../model/member.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class ParticipationRuleCard extends StatelessWidget {
  const ParticipationRuleCard({
    required this.feeController,
    required this.policy,
    required this.people,
    this.excludedParticipationMembers = const [],
    required this.onEnabledChanged,
    required this.onFeeChanged,
    required this.onToggleChargedMember,
    super.key,
  });

  final TextEditingController feeController;
  final AdmissionPolicy policy;
  final List<Member> people;
  final List<String> excludedParticipationMembers;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<String> onFeeChanged;
  final ValueChanged<String> onToggleChargedMember;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final memberNames = people.map((member) => member.name).toList();
    final autoExcludedMembers = excludedParticipationMembers.toSet();
    final applicableMembers = policy.applicableMembers(memberNames, additionalExcludedMembers: excludedParticipationMembers);

    return SectionCard(
      title: l10n.text('participationRuleTitle'),
      child: Column(
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.text('participationRuleEnabled')),
            subtitle: Text(l10n.text('participationRuleDescription')),
            value: policy.enabled,
            onChanged: onEnabledChanged,
          ),
          if (policy.enabled) ...[
            const SizedBox(height: 8),
            TextField(
              controller: feeController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: onFeeChanged,
              decoration: InputDecoration(labelText: l10n.text('participationFeeLabel')),
            ),
            const SizedBox(height: 12),
            if (people.isEmpty)
              Align(alignment: Alignment.centerLeft, child: Text(l10n.text('addMembersFirst')))
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.text('chargedMembersLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        people.map((member) {
                          final isAutoExcluded = autoExcludedMembers.contains(member.name);
                          final isSelected = policy.chargedMembers.contains(member.name) && !isAutoExcluded;
                          return FilterChip(
                            selected: isSelected,
                            onSelected: isAutoExcluded ? null : (_) => onToggleChargedMember(member.name),
                            label: Text(member.name),
                          );
                        }).toList(),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.format('participationPreviewLabel', {
                  'members': applicableMembers.isEmpty ? '-' : applicableMembers.join(', '),
                  'total': formatCurrency(policy.totalCost(memberNames, additionalExcludedMembers: excludedParticipationMembers)),
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
