import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/member.dart';
import '../util/beverage_util.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class DrinkOrderFormCard extends StatelessWidget {
  const DrinkOrderFormCard({
    required this.countController,
    required this.unitPriceController,
    required this.customBeverageController,
    required this.people,
    required this.splitMembers,
    required this.isDrinkerAware,
    required this.selectedPayer,
    required this.selectedBeverageType,
    required this.onPayerChanged,
    required this.onBeverageTypeChanged,
    required this.onCustomBeverageChanged,
    required this.onAddDrinkOrder,
    super.key,
  });

  final TextEditingController countController;
  final TextEditingController unitPriceController;
  final TextEditingController customBeverageController;
  final List<Member> people;
  final List<Member> splitMembers;
  final bool isDrinkerAware;
  final String selectedPayer;
  final String selectedBeverageType;
  final ValueChanged<String> onPayerChanged;
  final ValueChanged<String> onBeverageTypeChanged;
  final ValueChanged<String> onCustomBeverageChanged;
  final VoidCallback onAddDrinkOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('drinkOrderTitle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (people.isNotEmpty)
            DropdownButtonFormField<String>(
              value: selectedPayer.isEmpty ? null : selectedPayer,
              decoration: InputDecoration(labelText: l10n.text('paidByLabel')),
              items: people.map((person) => DropdownMenuItem<String>(value: person.name, child: Text(person.name))).toList(),
              onChanged: (value) {
                if (value != null) {
                  onPayerChanged(value);
                }
              },
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedBeverageType,
            decoration: InputDecoration(labelText: l10n.text('beverageTypeLabel')),
            items: beverageTypes.map((type) => DropdownMenuItem<String>(value: type, child: Text(beverageTypeLabel(l10n, type)))).toList(),
            onChanged: (value) {
              if (value != null) {
                onBeverageTypeChanged(value);
              }
            },
          ),
          if (isCustomBeverageType(selectedBeverageType)) ...[
            const SizedBox(height: 12),
            TextField(
              controller: customBeverageController,
              onChanged: onCustomBeverageChanged,
              decoration: InputDecoration(labelText: l10n.text('customBeverageLabel'), hintText: l10n.text('customBeverageHint')),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: countController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.text('bottleCountLabel')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: unitPriceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [ThousandsSeparatorInputFormatter()],
                  decoration: InputDecoration(labelText: l10n.text('unitPriceLabel')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (splitMembers.isEmpty)
            Text(isDrinkerAware ? l10n.text('noDrinkersConfigured') : l10n.text('noAlcoholSettlementMembers'))
          else
            Text(
              l10n.format(isDrinkerAware ? 'drinkSplitWithLabel' : 'drinkSplitWithAllMembersLabel', {
                'members': splitMembers.map((person) => person.name).join(', '),
              }),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: people.isEmpty || splitMembers.isEmpty ? null : onAddDrinkOrder,
              icon: const Icon(Icons.liquor_rounded),
              label: Text(l10n.text('addDrinkOrderButton')),
            ),
          ),
        ],
      ),
    );
  }
}
