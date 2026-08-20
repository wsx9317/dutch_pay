import 'package:flutter/material.dart';

import '../screen/home_screen.dart';

abstract final class AppRouter {
  static const String initialRoute = HomeScreen.routeName;

  static Map<String, WidgetBuilder> get routes => {
        HomeScreen.routeName: (_) => const HomeScreen(),
      };
}
