import 'package:flutter/material.dart';

import 'package:inventory_scanner/models/stock_transaction.dart';
import 'package:inventory_scanner/screens/add_edit_product_screen.dart';
import 'package:inventory_scanner/screens/scanner_screen.dart';
import 'package:inventory_scanner/screens/stock_update_screen.dart';
import 'package:inventory_scanner/services/inventory_service.dart';
import 'package:inventory_scanner/utils/app_theme.dart';
import 'package:inventory_scanner/widgets/empty_state.dart';
import 'package:inventory_scanner/widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final InventoryService _service = InventoryService.instance;

  int _totalProducts = 0;
  int _totalQuantity = 0;
  int _lowStockCount = 0;
  List<StockTransaction> _activity = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats = await _service.getDashboardStats();
      final activity = await _service.getRecentActivity(limit: 8);
      if (!mounted) return;
      setState(() {
        _totalProducts = stats['totalProducts'] ?? 0;
        _totalQuantity = stats['totalQuantity'] ?? 0;
        _lowStockCount = stats['lowStockCount'] ?? 0;
        _activity = activity;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = InventoryService.friendlyError(e);
      });
    }
  }

  Future<void> _openScanner() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );
    if (mounted) _load();
  }

  Future<void> _openAddProduct() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddEditProductScreen()),
    );
    if (mounted) _load();
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        iconColor: AppColors.danger,
        title: 'Could not load the dashboard',
        message: _error!,
        actionLabel: 'Try again',
        onAction: () {
          setState(() => _loading = true);
          _load();
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Scanner banner
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Scan a product',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Point your camera at a QR code to find a product '
                  'and update its stock.',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: _openScanner,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                  ),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Open scanner'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Total products',
                  value: '$_totalProducts',
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: StatCard(
                  icon: Icons.layers_outlined,
                  label: 'Total stock',
                  value: '$_totalQuantity',
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          StatCard(
            icon: Icons.warning_amber_rounded,
            label: 'Low-stock items',
            value: '$_lowStockCount',
            color: _lowStockCount > 0 ? AppColors.warning : AppColors.success,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _openAddProduct,
            icon: const Icon(Icons.add),
            label: const Text('Add new product'),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            'Recent activity',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_activity.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                'No activity yet. Add a product or update stock and it '
                'will appear here.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            ..._activity.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: HistoryTile(transaction: t, showProductName: true),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: _buildBody(),
    );
  }
}