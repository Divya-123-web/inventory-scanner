import 'package:flutter/material.dart';

import 'package:inventory_scanner/models/product.dart';
import 'package:inventory_scanner/screens/add_edit_product_screen.dart';
import 'package:inventory_scanner/screens/stock_update_screen.dart';
import 'package:inventory_scanner/services/inventory_service.dart';
import 'package:inventory_scanner/utils/app_theme.dart';
import 'package:inventory_scanner/utils/helpers.dart';

/// Shows one product and lets the user update stock, edit or delete it.
/// Pops with `true` when anything changed, so the previous screen can refresh.
class ProductDetailsScreen extends StatefulWidget {
  final Product product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  final InventoryService _service = InventoryService.instance;
  late Product _product;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  Future<void> _openStockUpdate() async {
    final updated = await Navigator.push<Product>(
      context,
      MaterialPageRoute(
        builder: (_) => StockUpdateScreen(product: _product),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _product = updated;
        _changed = true;
      });
    }
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.push<Product>(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditProductScreen(product: _product),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _product = updated;
        _changed = true;
      });
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          '"${_product.name}" will be removed from your inventory. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteProduct(_product);
      if (!mounted) return;
      showAppSnackBar(context, 'Product deleted');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, InventoryService.friendlyError(e),
          isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool outOfStock = _product.quantity == 0;
    final Color quantityColor = outOfStock
        ? AppColors.danger
        : _product.isLowStock
            ? AppColors.warning
            : AppColors.success;
    final double stockValue = _product.price * _product.quantity;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Product Details')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          size: 32,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _product.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${_product.quantity}',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: quantityColor,
                        ),
                      ),
                      Text(
                        outOfStock
                            ? 'Out of stock'
                            : _product.isLowStock
                                ? 'Low stock'
                                : 'in stock',
                        style: TextStyle(
                          color: quantityColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      _DetailRow(label: 'Product ID', value: _product.productId),
                      const Divider(height: 1),
                      _DetailRow(label: 'Category', value: _product.category),
                      const Divider(height: 1),
                      _DetailRow(
                        label: 'Price',
                        value: Formatters.currency(_product.price),
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        label: 'Stock value',
                        value: Formatters.currency(stockValue),
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        label: 'Low-stock limit',
                        value: '${_product.lowStockThreshold}',
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        label: 'Added on',
                        value: Formatters.dateTime(_product.createdAt),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _openStockUpdate,
                icon: const Icon(Icons.swap_vert),
                label: const Text('Update stock'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _openEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit product'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _confirmDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete product'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}