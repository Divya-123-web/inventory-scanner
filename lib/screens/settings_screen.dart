import 'package:flutter/material.dart';

import 'package:inventory_scanner/utils/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const String appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings & About')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner,
                      size: 40,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Inventory Scanner',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'Version $appVersion  •  Prototype FL-012',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'A mobile app that helps a small shop manage products '
                    'and stock by scanning QR codes or entering product '
                    'details manually.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textDark),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _InfoCard(
            icon: Icons.storage_outlined,
            title: 'Local storage',
            text: 'All products and stock history are saved in a SQLite '
                'database on this device. No internet connection or '
                'external server is used, and your data stays on your phone.',
          ),
          const SizedBox(height: AppSpacing.md),
          const _InfoCard(
            icon: Icons.qr_code_2,
            title: 'Supported QR contents',
            text: 'A plain product ID (P-1001), a prefixed ID '
                '(INV:P-1001), or JSON such as {"productId":"P-1001"}.',
          ),
          const SizedBox(height: AppSpacing.md),
          const _InfoCard(
            icon: Icons.code,
            title: 'Built with',
            text: 'Flutter, Dart, Material Design 3, sqflite (SQLite) '
                'and mobile_scanner.',
          ),
          const SizedBox(height: AppSpacing.md),
          const _InfoCard(
            icon: Icons.business_center_outlined,
            title: 'Sample data',
            text: 'Products used for demonstration are fictional.',
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    text,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}