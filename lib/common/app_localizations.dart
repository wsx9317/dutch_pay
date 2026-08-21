import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = <Locale>[
    Locale('ko'),
    Locale('ja'),
    Locale('en'),
  ];

  static Locale resolveLocale(Locale locale) {
    final languageCode = locale.languageCode;
    if (languageCode == 'ko') {
      return const Locale('ko');
    }
    if (languageCode == 'ja') {
      return const Locale('ja');
    }
    return const Locale('en');
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  late final Map<String, String> _localizedValues;

  static AppLocalizations of(BuildContext context) {
    final localizations = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );

    if (localizations == null) {
      throw StateError('AppLocalizations is not available in this context.');
    }

    return localizations;
  }

  Future<void> load() async {
    final resolvedLocale = resolveLocale(locale);
    final rawJson = await rootBundle.loadString(
      'assets/lang/${resolvedLocale.languageCode}.json',
    );
    final decoded = json.decode(rawJson) as Map<String, dynamic>;
    _localizedValues = decoded.map(
      (key, value) => MapEntry(key, value.toString()),
    );
  }

  String text(String key) => _localizedValues[key] ?? key;

  String format(String key, Map<String, String> replacements) {
    var message = text(key);

    for (final entry in replacements.entries) {
      message = message.replaceAll('{${entry.key}}', entry.value);
    }

    return message;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any(
      (supportedLocale) => supportedLocale.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final localizations = AppLocalizations(AppLocalizations.resolveLocale(locale));
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) {
    return false;
  }
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
