import 'package:flutter/material.dart';

import '../common/app_localizations.dart';
import '../model/member.dart';
import '../util/currency_util.dart';
import 'section_card.dart';

class ExpenseFormCard extends StatelessWidget {
  const ExpenseFormCard({
    required this.titleController,
    required this.amountController,
    required this.people,
    required this.selectedPayer,
    required this.onPayerChanged,
    required this.onAddExpense,
    super.key,
  });

  final TextEditingController titleController;
  final TextEditingController amountController;
  final List<Member> people;
  final String selectedPayer;
  final ValueChanged<String> onPayerChanged;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return SectionCard(
      title: l10n.text('sharedExpenseTitle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.text('expenseNameLabel'))),
          const SizedBox(height: 12),
          if (people.isNotEmpty) ...[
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
          ],
          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [ThousandsSeparatorInputFormatter()],
            decoration: InputDecoration(labelText: l10n.text('amountLabel')),
          ),
          const SizedBox(height: 12),
          if (people.isEmpty)
            Text(l10n.text('addMembersFirst'))
          else
            Text(
              l10n.format('splitWithAllMembersLabel', {'count': people.length.toString()}),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: people.isEmpty ? null : onAddExpense,
              icon: const Icon(Icons.receipt_long_rounded),
              label: Text(l10n.text('addExpenseButton')),
            ),
          ),
        ],
      ),
    );
  }
}
