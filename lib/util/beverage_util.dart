import '../common/app_localizations.dart';

const beverageTypes = <String>[
  'soju',
  'beer',
  'makgeolli',
  'spirits',
  'custom',
];

bool isCustomBeverageType(String beverageType) => beverageType == 'custom';

String beverageTypeLabel(AppLocalizations localizations, String beverageType) {
  switch (beverageType) {
    case 'beer':
      return localizations.text('beverageBeer');
    case 'makgeolli':
      return localizations.text('beverageMakgeolli');
    case 'spirits':
      return localizations.text('beverageSpirits');
    case 'custom':
      return localizations.text('beverageCustom');
    case 'soju':
      return localizations.text('beverageSoju');
    default:
      return beverageType;
  }
}
