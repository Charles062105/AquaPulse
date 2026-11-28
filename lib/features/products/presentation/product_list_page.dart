import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/customer_navigation_bar.dart';
import '../../../app/routes.dart';
import '../../../models/product.dart';
import '../../cart/providers/cart_provider.dart';
import '../providers/product_provider.dart';

class ProductListPage extends StatelessWidget {
  const ProductListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    final cart = context.watch<CartProvider>();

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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              onChanged: products.setQuery,
              decoration: const InputDecoration(
                hintText: 'Search water products',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                    side: const BorderSide(color: Color(0xFFDCEBF2)),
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
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_off_outlined,
                            size: 40,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Could not load products.',
                            style: Theme.of(context).textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Check your connection or account access, then try again.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: products.reload,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : products.products.isEmpty
                ? const Center(child: Text('No matching products.'))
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
                                added ? '${product.name} added to cart.' : 'Maximum of 3 different products per order.',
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
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 54,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F3FC),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: product.imageUrl.isEmpty
                  ? Icon(
                      Icons.water_drop_rounded,
                      color: Theme.of(context).colorScheme.primary,
                      size: 28,
                    )
                  : Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.water_drop_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '₱${product.price.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        isOrderable ? Icons.check_circle : Icons.cancel,
                        size: 13,
                        color: isOrderable ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        isOrderable ? 'Available' : 'Unavailable',
                        style: TextStyle(
                          color: isOrderable ? Colors.green : Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      OutlinedButton(
                        onPressed: onDetails,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(72, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Details'),
                      ),
                      FilledButton(
                        onPressed: isOrderable ? onAdd : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(90, 34),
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
    );
  }
}
