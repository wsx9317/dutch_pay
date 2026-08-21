import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/admission_policy.dart';
import '../model/member.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class RoundSectionCard extends StatelessWidget {
  const RoundSectionCard({
    required this.roundNumber,
    required this.people,
    required this.selectedMembers,
    required this.exemptMembers,
    required this.titleController,
    required this.amountController,
    required this.admissionPolicy,
    this.excludedParticipationMembers = const [],
    required this.onToggleChargedMember,
    required this.onToggleMember,
    required this.onToggleExemptMember,
    required this.onNextRound,
    super.key,
  });

  final int roundNumber;
  final List<Member> people;
  final List<Member> selectedMembers;
  final List<Member> exemptMembers;
  final TextEditingController titleController;
  final TextEditingController amountController;
  final AdmissionPolicy admissionPolicy;
  final List<String> excludedParticipationMembers;
  final ValueChanged<String> onToggleChargedMember;
  final ValueChanged<String> onToggleMember;
  final ValueChanged<String> onToggleExemptMember;
  final VoidCallback onNextRound;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final memberNames = people.map((member) => member.name).toList(growable: false);
    final autoExcludedMembers = excludedParticipationMembers.toSet();
    final applicableMembers = admissionPolicy.applicableMembers(memberNames, additionalExcludedMembers: excludedParticipationMembers);

    return SectionCard(
      title: l10n.text('roundSectionTitle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.format('roundLabel', {'round': roundNumber.toString()}),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.format('roundMembersSummaryLabel', {
              'members': selectedMembers.isEmpty ? '-' : selectedMembers.map((member) => member.name).join(', '),
            }),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.format('roundExemptSummaryLabel', {
              'members': exemptMembers.isEmpty ? '-' : exemptMembers.map((member) => member.name).join(', '),
            }),
          ),
          const SizedBox(height: 12),
          TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.text('roundTitleLabel'))),
          const SizedBox(height: 12),
          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l10n.text('roundAmountLabel')),
          ),
          const SizedBox(height: 12),
          if (admissionPolicy.enabled) ...[
            Text(l10n.text('participationPayersTitle'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              l10n.format('participationPreviewLabel', {
                'members': applicableMembers.isEmpty ? '-' : applicableMembers.join(', '),
                'total': formatCurrency(admissionPolicy.totalCost(memberNames, additionalExcludedMembers: excludedParticipationMembers)),
              }),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  people.map((member) {
                    final isAutoExcluded = autoExcludedMembers.contains(member.name);
                    final isSelected = admissionPolicy.chargedMembers.contains(member.name) && !isAutoExcluded;
                    return FilterChip(
                      selected: isSelected,
                      onSelected: isAutoExcluded ? null : (_) => onToggleChargedMember(member.name),
                      label: Text(member.name),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (people.isEmpty)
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
                      people.map((member) {
                        final isSelected = selectedMembers.any((selected) => selected.name == member.name);
                        return FilterChip(selected: isSelected, onSelected: (_) => onToggleMember(member.name), label: Text(member.name));
                      }).toList(),
                ),
                const SizedBox(height: 12),
                Text(l10n.text('roundExemptMembersLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      selectedMembers.map((member) {
                        final isExempt = exemptMembers.any((exemptMember) => exemptMember.name == member.name);
                        return FilterChip(
                          selected: isExempt,
                          onSelected: (_) => onToggleExemptMember(member.name),
                          label: Text(member.name),
                        );
                      }).toList(),
                ),
              ],
            ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: people.isEmpty ? null : onNextRound,
              icon: const Icon(Icons.skip_next_rounded),
              label: Text(l10n.text('nextRoundButton')),
            ),
          ),
        ],
      ),
    );
  }
}
