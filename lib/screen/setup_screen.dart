import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/app_colors.dart';
import '../common/app_localizations.dart';
import '../provider/dutch_pay_provider.dart';
import '../widget/section_card.dart';
import '../widget/settings_card.dart';
import 'home_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  static const String routeName = '/';

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _organizerController;
  late final TextEditingController _participationFeeController;

  @override
  void initState() {
    super.initState();
    _organizerController = TextEditingController();
    _participationFeeController = TextEditingController();
  }

  @override
  void dispose() {
    _organizerController.dispose();
    _participationFeeController.dispose();
    super.dispose();
  }

  void _syncController(TextEditingController controller, String value) {
    if (controller.text == value) {
      return;
    }

    controller.value = controller.value.copyWith(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
      composing: TextRange.empty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.text('appTitle'))),
      body: SafeArea(
        child: Consumer<DutchPayProvider>(
          builder: (context, provider, _) {
            if (!provider.isReady) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [const CircularProgressIndicator(), const SizedBox(height: 12), Text(l10n.text('loadingLabel'))],
                ),
              );
            }

            _syncController(
              _participationFeeController,
              provider.admissionPolicy.feeAmount <= 0 ? '' : provider.admissionPolicy.feeAmount.toStringAsFixed(0),
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF8B6CFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.text('setupTitle'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(
                        l10n.text('setupDescription'),
                        style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: l10n.text('setupOrganizerTitle'),
                  child: TextField(
                    controller: _organizerController,
                    decoration: InputDecoration(
                      labelText: l10n.text('organizerNameLabel'),
                      hintText: l10n.text('organizerNameHint'),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SettingsCard(
                  isAlcoholMeeting: provider.isAlcoholMeeting,
                  mode: provider.mode,
                  onAlcoholMeetingChanged: provider.updateAlcoholMeeting,
                  onModeChanged: provider.updateMode,
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: l10n.text('participationRuleTitle'),
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.text('participationRuleEnabled')),
                        subtitle: Text(l10n.text('participationRuleDescription')),
                        value: provider.admissionPolicy.enabled,
                        onChanged: provider.updateAdmissionEnabled,
                      ),
                      if (provider.admissionPolicy.enabled) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: _participationFeeController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (value) {
                            provider.updateAdmissionFeeAmount(double.tryParse(value.trim()) ?? 0);
                          },
                          decoration: InputDecoration(labelText: l10n.text('participationFeeLabel')),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      final organizerName = _organizerController.text.trim();
                      if (organizerName.isEmpty) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(l10n.text('emptyPerson'))));
                        return;
                      }

                      final added = provider.addPerson(organizerName, isDrinker: false);
                      if (!added) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(l10n.text('duplicatePerson'))));
                        return;
                      }

                      provider.updateOrganizerName(organizerName);
                      Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
                    },
                    child: Text(l10n.text('createMeetingButton')),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
