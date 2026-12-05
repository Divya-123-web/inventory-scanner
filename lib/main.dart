import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:inventory_scanner/screens/splash_screen.dart';
import 'package:inventory_scanner/utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const InventoryScannerApp());
}

class InventoryScannerApp extends StatelessWidget {
  const InventoryScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inventory Scanner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
    );
  }
}