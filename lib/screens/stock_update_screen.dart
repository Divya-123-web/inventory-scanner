import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:inventory_scanner/models/product.dart';
import 'package:inventory_scanner/models/stock_transaction.dart';
import 'package:inventory_scanner/services/inventory_service.dart';
import 'package:inventory_scanner/utils/app_theme.dart';
import 'package:inventory_scanner/utils/helpers.dart';

/// Increase or decrease the stock of one product.
/// Pops with the latest [Product] so the previous screen can refresh.
class StockUpdateScreen extends StatefulWidget {
  final Product product;

  const StockUpdateScreen({super.key, required this.product});

  @override
  State<StockUpdateScreen> createState() => _StockUpdateScreenState();
}

class _StockUpdateScreenState extends State<StockUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final InventoryService _service = InventoryService.instance;

  late Product _product;
  List<StockTransaction> _history = [];
  bool _increase = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _loadHistory();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final history = await _service.getHistoryFor(_product);
      if (!mounted) return;
      setState(() => _history = history);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not load stock history.',
          isError: true);
    }
  }

  Future<void> _apply() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = int.parse(_amountController.text.trim());
    final note = _noteController.text;

    setState(() => _saving = true);
    try {
      final updated = _increase
          ? await _service.increaseStock(_product, amount, note: note)
          : await _service.decreaseStock(_product, amount, note: note);
      final history = await _service.getHistoryFor(updated);

      if (!mounted) return;
      setState(() {
        _product = updated;
        _history = history;
        _saving = false;
      });
      _amountController.clear();
      _noteController.clear();
      FocusScope.of(context).unfocus();
      showAppSnackBar(
        context,
        _increase
            ? 'Added $amount. New stock: ${updated.quantity}'
            : 'Removed $amount. New stock: ${updated.quantity}',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _product);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Update Stock')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Text(
                        _product.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'ID: ${_product.productId}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${_product.quantity}',
                        style: TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w800,
                          color: quantityColor,
                        ),
                      ),
                      const Text(
                        'current stock',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                      if (_product.isLowStock) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: quantityColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  size: 18, color: quantityColor),
                              const SizedBox(width: 6),
                              Text(
                                outOfStock
                                    ? 'Out of stock'
                                    : 'Low stock (limit: ${_product.lowStockThreshold})',
                                style: TextStyle(
                                  color: quantityColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: true,
                          label: Text('Increase'),
                          icon: Icon(Icons.add),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text('Decrease'),
                          icon: Icon(Icons.remove),
                        ),
                      ],
                      selected: {_increase},
                      onSelectionChanged: (selection) {
                        setState(() => _increase = selection.first);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        prefixIcon: Icon(Icons.numbers),
                      ),
                      validator: Validators.positiveQuantity,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [1, 5, 10]
                          .map(
                            (n) => ActionChip(
                              label: Text('$n'),
                              onPressed: () => _amountController.text = '$n',
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _noteController,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        prefixIcon: Icon(Icons.notes),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: _saving ? null : _apply,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(_increase ? Icons.add : Icons.remove),
                      label: Text(
                          _increase ? 'Add to stock' : 'Remove from stock'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const Text(
                'Stock history',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_history.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    'No history yet.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              else
                ..._history.take(15).map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: HistoryTile(transaction: t),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line of stock history. Also used by the dashboard.
class HistoryTile extends StatelessWidget {
  final StockTransaction transaction;
  final bool showProductName;

  const HistoryTile({
    super.key,
    required this.transaction,
    this.showProductName = false,
  });

  Color get _color {
    switch (transaction.type) {
      case 'INCREASE':
        return AppColors.success;
      case 'DECREASE':
      case 'DELETED':
        return AppColors.danger;
      case 'ADDED':
        return AppColors.primary;
      default:
        return AppColors.textMuted;
    }
  }

  IconData get _icon {
    switch (transaction.type) {
      case 'INCREASE':
        return Icons.add_circle_outline;
      case 'DECREASE':
        return Icons.remove_circle_outline;
      case 'ADDED':
        return Icons.fiber_new_outlined;
      case 'DELETED':
        return Icons.delete_outline;
      default:
        return Icons.edit_outlined;
    }
  }

  String get _label {
    switch (transaction.type) {
      case 'INCREASE':
        return 'Stock added';
      case 'DECREASE':
        return 'Stock removed';
      case 'ADDED':
        return 'Product added';
      case 'DELETED':
        return 'Product deleted';
      default:
        return 'Product edited';
    }
  }

  @override
  Widget build(BuildContext context) {
    final change = transaction.quantityChange;
    final changeText = change > 0 ? '+$change' : '$change';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(_icon, color: _color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    showProductName
                        ? '$_label: ${transaction.productName}'
                        : _label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.dateTime(transaction.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (transaction.note.isNotEmpty)
                    Text(
                      transaction.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  changeText,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _color,
                  ),
                ),
                Text(
                  '${transaction.quantityBefore} → ${transaction.quantityAfter}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}