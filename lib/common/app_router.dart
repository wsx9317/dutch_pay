import 'package:flutter/material.dart';

import '../screen/home_screen.dart';
import '../screen/setup_screen.dart';

abstract final class AppRouter {
  static const String initialRoute = SetupScreen.routeName;

  static Map<String, WidgetBuilder> get routes => {
    SetupScreen.routeName: (_) => const SetupScreen(),
    HomeScreen.routeName: (_) => const HomeScreen(),
  };
}
