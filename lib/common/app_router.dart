import 'package:flutter/material.dart';

import '../screen/meeting_setup_screen.dart';
import '../screen/home_screen.dart';

abstract final class AppRouter {
  static const String initialRoute = MeetingSetupScreen.routeName;

  static Map<String, WidgetBuilder> get routes => {
    MeetingSetupScreen.routeName: (_) => const MeetingSetupScreen(),
    HomeScreen.routeName: (_) => const HomeScreen(),
  };
}
