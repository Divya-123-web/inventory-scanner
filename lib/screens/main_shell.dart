import 'package:flutter/material.dart';

import 'package:inventory_scanner/screens/dashboard_screen.dart';
import 'package:inventory_scanner/screens/inventory_list_screen.dart';
import 'package:inventory_scanner/screens/scanner_screen.dart';
import 'package:inventory_scanner/screens/settings_screen.dart';

/// The main screen with the bottom navigation bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  // Changing this number rebuilds the current tab, so it reloads fresh data
  // from the database.
  int _refreshCounter = 0;

  Widget _screenFor(int index) {
    switch (index) {
      case 1:
        return const InventoryListScreen();
      case 3:
        return const SettingsScreen();
      default:
        return const DashboardScreen();
    }
  }

  Future<void> _openScanner() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );
    if (mounted) {
      setState(() => _refreshCounter++);
    }
  }

  void _onDestinationSelected(int index) {
    if (index == 2) {
      _openScanner();
      return;
    }
    setState(() {
      _index = index;
      _refreshCounter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeyedSubtree(
        key: ValueKey('tab-$_index-$_refreshCounter'),
        child: _screenFor(_index),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onDestinationSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}