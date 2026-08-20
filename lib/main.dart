import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common/dutch_pay_app.dart';
import 'provider/dutch_pay_provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => DutchPayProvider(),
      child: const DutchPayApp(),
    ),
  );
}
