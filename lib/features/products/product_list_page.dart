import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/customer_navigation_bar.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/products/product_provider.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<ProductProvider>().query,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    final cart = context.watch<CartProvider>();
    if (_searchController.text != products.query) {
      _searchController.value = TextEditingValue(
        text: products.query,
        selection: TextSelection.collapsed(offset: products.query.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            tooltip: 'Cart',
            icon: Badge(
              isLabelVisible: cart.distinctProductCount > 0,
              label: Text('${cart.distinctProductCount}'),
              child: const Icon(Icons.shopping_cart),
            ),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.cart),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: _searchController,
                  onChanged: products.setQuery,
                  decoration: InputDecoration(
                    hintText: 'Search water products',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: products.query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              products.setQuery('');
                            },
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: ProductFilter.values.map((filter) {
                    final label = switch (filter) {
                      ProductFilter.all => 'All sizes',
                      ProductFilter.fiveGallon => '5 Gallon',
                      ProductFilter.oneGallon => '1 Gallon',
                      ProductFilter.bottle500Ml => '500 mL Bottle',
                      ProductFilter.purified => 'Purified',
                    };
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: products.filter == filter,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.cardBorder),
                        onSelected: (_) => products.setFilter(filter),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: products.loading
                    ? const Center(child: CircularProgressIndicator())
                    : products.loadError != null
                    ? AppErrorView(
                        title: 'Could not load products.',
                        message: 'Check your connection or account access, then try again.',
                        onRetry: products.reload,
                      )
                    : products.products.isEmpty
                    ? AppEmptyView(
                        icon: Icons.water_drop_outlined,
                        title: 'No matching products.',
                        action:
                            products.query.isNotEmpty ||
                                products.filter != ProductFilter.all
                            ? OutlinedButton(
                                onPressed: () {
                                  _searchController.clear();
                                  products.setQuery('');
                                  products.setFilter(ProductFilter.all);
                                },
                                child: const Text('Clear filters'),
                              )
                            : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        itemCount: products.products.length,
                        itemBuilder: (context, index) {
                          final product = products.products[index];
                          return _CatalogProductCard(
                            product: product,
                            onAdd: () {
                              final added = context.read<CartProvider>().add(
                                product.id,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added
                                        ? '${product.name} added to cart.'
                                        : 'Maximum of ${AppConstants.maxDistinctProducts} different products per order.',
                                  ),
                                ),
                              );
                            },
                            onDetails: () => Navigator.pushNamed(
                              context,
                              AppRoutes.productDetail,
                              arguments: product,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const CustomerNavigationBar(selectedIndex: 1),
    );
  }
}

class _CatalogProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  final VoidCallback onDetails;

  const _CatalogProductCard({
    required this.product,
    required this.onAdd,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final isOrderable = product.isOrderable;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onDetails,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppProductImage(
                url: product.imageUrl,
                semanticLabel: product.name,
                width: 60,
                height: 64,
                borderRadius: 12,
                iconSize: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      product.description.isEmpty
                          ? '${product.sizeLabel} · Clean, refreshing water for your home.'
                          : product.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          AppConstants.formatMoney(product.price),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOrderable ? Icons.check_circle : Icons.cancel,
                              size: 14,
                              color: isOrderable
                                  ? Colors.green.shade700
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isOrderable ? 'Available' : 'Unavailable',
                              style: TextStyle(
                                color: isOrderable
                                    ? Colors.green.shade700
                                    : Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton(
                          onPressed: onDetails,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(76, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Details'),
                        ),
                        FilledButton(
                          onPressed: isOrderable ? onAdd : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(96, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Add to Cart'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
