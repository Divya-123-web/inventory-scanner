import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:inventory_scanner/models/product.dart';
import 'package:inventory_scanner/services/inventory_service.dart';
import 'package:inventory_scanner/utils/app_theme.dart';
import 'package:inventory_scanner/utils/helpers.dart';

/// Adds a new product, or edits an existing one when [product] is given.
/// [initialProductId] pre-fills the ID field (used after an unknown scan).
/// Pops with the saved [Product] when saving succeeds.
class AddEditProductScreen extends StatefulWidget {
  final Product? product;
  final String? initialProductId;

  const AddEditProductScreen({
    super.key,
    this.product,
    this.initialProductId,
  });

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _thresholdController = TextEditingController(text: '5');

  final InventoryService _service = InventoryService.instance;
  List<String> _categories = [];
  bool _saving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    if (p != null) {
      _productIdController.text = p.productId;
      _nameController.text = p.name;
      _categoryController.text = p.category;
      _priceController.text = p.price.toString();
      _quantityController.text = p.quantity.toString();
      _thresholdController.text = p.lowStockThreshold.toString();
    } else if (widget.initialProductId != null) {
      _productIdController.text = widget.initialProductId!;
    }
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _service.getCategories();
      if (!mounted) return;
      setState(() => _categories = categories);
    } catch (_) {
      // Category suggestions are optional, so errors are ignored here.
    }
  }

  @override
  void dispose() {
    _productIdController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final price = double.parse(_priceController.text.trim());
      final threshold = int.parse(_thresholdController.text.trim());
      final Product result;

      if (_isEditing) {
        result = await _service.editProduct(
          widget.product!,
          name: _nameController.text,
          category: _categoryController.text,
          price: price,
          lowStockThreshold: threshold,
        );
      } else {
        result = await _service.addProduct(
          productId: _productIdController.text,
          name: _nameController.text,
          category: _categoryController.text,
          price: price,
          quantity: int.parse(_quantityController.text.trim()),
          lowStockThreshold: threshold,
        );
      }

      if (!mounted) return;
      showAppSnackBar(
        context,
        _isEditing ? 'Product updated' : 'Product added',
      );
      Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(context, InventoryService.friendlyError(e),
          isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Product' : 'Add Product'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              TextFormField(
                controller: _productIdController,
                enabled: !_isEditing,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Product ID',
                  helperText: _isEditing
                      ? 'The product ID cannot be changed'
                      : 'This is the value stored in the QR code',
                  prefixIcon: const Icon(Icons.qr_code_2),
                ),
                validator: Validators.productId,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Product name',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                validator: (v) => Validators.requiredText(v, 'Product name'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _categoryController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (v) => Validators.requiredText(v, 'Category'),
              ),
              if (_categories.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: _categories
                      .map(
                        (c) => ActionChip(
                          label: Text(c),
                          onPressed: () => setState(
                            () => _categoryController.text = c,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Price (₹)',
                  prefixIcon: Icon(Icons.currency_rupee),
                ),
                validator: Validators.price,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _quantityController,
                enabled: !_isEditing,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Quantity in stock',
                  helperText: _isEditing
                      ? 'Change stock from the Update Stock screen'
                      : null,
                  prefixIcon: const Icon(Icons.numbers),
                ),
                validator: Validators.quantity,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _thresholdController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Low-stock limit',
                  helperText: 'Warn when quantity is at or below this number',
                  prefixIcon: Icon(Icons.warning_amber_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  final n = int.tryParse(v.trim());
                  if (n == null || n < 0) {
                    return 'Enter a whole number, 0 or more';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_isEditing ? 'Save changes' : 'Add product'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}