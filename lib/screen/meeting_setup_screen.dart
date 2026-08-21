import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/app_colors.dart';
import '../common/app_localizations.dart';
import '../model/settlement_mode.dart';
import '../provider/dutch_pay_provider.dart';
import '../util/currency_util.dart';
import 'home_screen.dart';

class MeetingSetupScreen extends StatefulWidget {
  const MeetingSetupScreen({super.key});

  static const String routeName = '/';

  @override
  State<MeetingSetupScreen> createState() => _MeetingSetupScreenState();
}

class _MeetingSetupScreenState extends State<MeetingSetupScreen> {
  late final TextEditingController _participationFeeController;
  late final TextEditingController _organizerController;
  bool _isAlcoholMeeting = false;
  bool _isParticipationFeeEnabled = false;
  SettlementMode _selectedSettlementMode = SettlementMode.equal;

  @override
  void initState() {
    super.initState();
    final provider = context.read<DutchPayProvider>();
    _isAlcoholMeeting = provider.isAlcoholMeeting;
    _isParticipationFeeEnabled = provider.admissionPolicy.enabled;
    _selectedSettlementMode = provider.mode;
    _participationFeeController = TextEditingController(
      text: provider.admissionPolicy.feeAmount > 0 ? formatAmount(provider.admissionPolicy.feeAmount) : '',
    );
    _organizerController = TextEditingController(text: provider.organizerName);
  }

  @override
  void dispose() {
    _participationFeeController.dispose();
    _organizerController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.text('mainTitle')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton(onPressed: context.read<DutchPayProvider>().toggleLocale, child: Text(l10n.text('localeButton'))),
          ),
        ],
      ),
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

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF8B6CFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.text('meetingCreateTitle'),
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.text('meetingCreateDescription'),
                        style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.text('settingsTitle'), style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 14),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.text('alcoholMeetingEnabled')),
                          subtitle: Text(l10n.text('alcoholMeetingDescription')),
                          value: _isAlcoholMeeting,
                          onChanged: (value) {
                            setState(() {
                              _isAlcoholMeeting = value;
                              if (!value) {
                                _selectedSettlementMode = SettlementMode.equal;
                              }
                            });
                          },
                        ),
                        if (_isAlcoholMeeting) ...[
                          RadioListTile<SettlementMode>(
                            contentPadding: EdgeInsets.zero,
                            value: SettlementMode.equal,
                            groupValue: _selectedSettlementMode,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedSettlementMode = value);
                              }
                            },
                            title: Text(l10n.text('modeEqualTitle')),
                            subtitle: Text(l10n.text('modeEqualDescription')),
                          ),
                          RadioListTile<SettlementMode>(
                            contentPadding: EdgeInsets.zero,
                            value: SettlementMode.drinkerAware,
                            groupValue: _selectedSettlementMode,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedSettlementMode = value);
                              }
                            },
                            title: Text(l10n.text('modeDrinkerTitle')),
                            subtitle: Text(l10n.text('modeDrinkerDescription')),
                          ),
                        ],
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.text('participationRuleEnabled')),
                          subtitle: Text(l10n.text('participationRuleDescription')),
                          value: _isParticipationFeeEnabled,
                          onChanged: (value) {
                            setState(() {
                              _isParticipationFeeEnabled = value;
                              if (!value) {
                                _participationFeeController.clear();
                              }
                            });
                          },
                        ),
                        if (_isParticipationFeeEnabled) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: _participationFeeController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: const [ThousandsSeparatorInputFormatter()],
                            decoration: InputDecoration(
                              labelText: l10n.text('participationFeeLabel'),
                              hintText: l10n.text('participationFeeHint'),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _organizerController,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(labelText: l10n.text('organizerNameLabel'), hintText: l10n.text('organizerNameHint')),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              final fee = parseAmount(_participationFeeController.text) ?? 0;
                              if (fee < 0) {
                                _showMessage(l10n.text('invalidAmount'));
                                return;
                              }

                              final created = provider.startMeeting(
                                isAlcoholMeeting: _isAlcoholMeeting,
                                participationFee: _isParticipationFeeEnabled ? fee : 0,
                                organizerName: _organizerController.text,
                                participationFeeEnabled: _isParticipationFeeEnabled,
                                settlementMode: _selectedSettlementMode,
                              );

                              if (!created) {
                                _showMessage(l10n.text('meetingCreateValidation'));
                                return;
                              }

                              Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
                            },
                            child: Text(l10n.text('createMeetingButton')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (provider.hasActiveMeeting) ...[
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.format('meetingHostLabel', {'host': provider.organizerName}),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.format('activeMeetingSummary', {
                              'type': provider.isAlcoholMeeting ? l10n.text('alcoholMeetingShort') : l10n.text('mealMeetingShort'),
                              'fee': formatAmount(provider.admissionPolicy.feeAmount),
                            }),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
                              },
                              child: Text(l10n.text('resumeMeetingButton')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
