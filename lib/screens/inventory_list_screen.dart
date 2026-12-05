import 'package:flutter/material.dart';

import 'package:inventory_scanner/models/product.dart';
import 'package:inventory_scanner/screens/add_edit_product_screen.dart';
import 'package:inventory_scanner/screens/product_details_screen.dart';
import 'package:inventory_scanner/services/inventory_service.dart';
import 'package:inventory_scanner/utils/app_theme.dart';
import 'package:inventory_scanner/widgets/empty_state.dart';
import 'package:inventory_scanner/widgets/product_card.dart';

class InventoryListScreen extends StatefulWidget {
  const InventoryListScreen({super.key});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  final InventoryService _service = InventoryService.instance;
  final TextEditingController _searchController = TextEditingController();

  List<Product> _products = [];
  List<String> _categories = [];
  String _query = '';
  String? _category;
  bool _lowOnly = false;
  
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final int id = ++_requestId;
    try {
      final products = await _service.getProducts(
        query: _query,
        category: _category,
        lowStockOnly: _lowOnly,
      );
      final categories = await _service.getCategories();

      // Ignore this result if a newer request has already started.
      if (!mounted || id != _requestId) return;

      // If the chosen category no longer exists, clear the filter.
      if (_category != null && !categories.contains(_category)) {
        _category = null;
        _load();
        return;
      }

      setState(() {
        _products = products;
        _categories = categories;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _loading = false;
        _error = InventoryService.friendlyError(e);
      });
    }
  }

  Future<void> _openDetails(Product product) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(product: product),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _openAdd() async {
    await Navigator.push<Product>(
      context,
      MaterialPageRoute(builder: (_) => const AddEditProductScreen()),
    );
    if (mounted) _load();
  }

  bool get _hasFilters =>
      _query.trim().isNotEmpty || _category != null || _lowOnly;

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        iconColor: AppColors.danger,
        title: 'Could not load products',
        message: _error!,
        actionLabel: 'Try again',
        onAction: () {
          setState(() => _loading = true);
          _load();
        },
      );
    }

    if (_products.isEmpty) {
      if (_hasFilters) {
        return const EmptyState(
          icon: Icons.search_off,
          title: 'No matching products',
          message: 'Try a different search or clear the filters.',
        );
      }
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'No products yet',
        message: 'Add your first product to start managing your inventory.',
        actionLabel: 'Add product',
        onAction: _openAdd,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          96,
        ),
        itemCount: _products.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final product = _products[index];
          return ProductCard(
            product: product,
            onTap: () => _openDetails(product),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inventory')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name or product ID',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                          _load();
                        },
                      ),
              ),
              onChanged: (value) {
                setState(() => _query = value);
                _load();
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                FilterChip(
                  label: const Text('Low stock'),
                  selected: _lowOnly,
                  avatar: const Icon(Icons.warning_amber_rounded, size: 18),
                  onSelected: (selected) {
                    setState(() => _lowOnly = selected);
                    _load();
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) {
                    setState(() => _category = null);
                    _load();
                  },
                ),
                for (final category in _categories) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    onSelected: (_) {
                      setState(() => _category = category);
                      _load();
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}