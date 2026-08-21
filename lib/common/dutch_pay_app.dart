import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../provider/dutch_pay_provider.dart';
import 'app_localizations.dart';
import 'app_router.dart';
import 'app_theme.dart';

class DutchPayApp extends StatelessWidget {
  const DutchPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DutchPayProvider>(
      builder: (context, provider, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: provider.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          onGenerateTitle: (context) => context.l10n.text('appTitle'),
          localeResolutionCallback: (locale, supportedLocales) {
            if (locale == null) {
              return AppLocalizations.resolveLocale(const Locale('en'));
            }

            final resolvedLocale = AppLocalizations.resolveLocale(locale);
            return supportedLocales.firstWhere(
              (supportedLocale) => supportedLocale.languageCode == resolvedLocale.languageCode,
              orElse: () => const Locale('en'),
            );
          },
          initialRoute: AppRouter.initialRoute,
          routes: AppRouter.routes,
        );
      },
    );
  }
}
