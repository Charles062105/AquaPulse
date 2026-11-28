import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/customer_navigation_bar.dart';
import '../../../app/routes.dart';
import '../../products/providers/product_provider.dart';
import '../providers/cart_provider.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final productProvider = context.watch<ProductProvider>();
    final products = {
      for (final product in productProvider.allProducts) product.id: product,
    };
    final subtotal = cart.items.fold<double>(
      0,
      (sum, item) =>
          sum + (products[item.productId]?.price ?? 0) * item.quantity,
    );
    final hasUnavailableItem = cart.items.any(
      (item) => products[item.productId]?.isOrderable != true,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Cart and Checkout')),
      body: cart.items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 52,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your cart is empty',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    const Text('Add a water refill to get started.'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.products),
                      child: const Text('Browse water'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    children: [
                      Text(
                        'Order summary',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ...cart.items.map((item) {
                        final product = products[item.productId];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.water_drop_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product?.name ?? 'Product unavailable',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        product == null || !product.isOrderable
                                            ? 'This product is no longer available.'
                                            : '₱${product.price.toStringAsFixed(0)} · ${product.sizeLabel}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      Row(
                                        children: [
                                          IconButton(
                                            tooltip: 'Decrease quantity',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.remove_circle_outline,
                                            ),
                                            onPressed: () => cart.setQuantity(
                                              item.productId,
                                              item.quantity - 1,
                                            ),
                                          ),
                                          Text('${item.quantity}'),
                                          IconButton(
                                            tooltip: 'Increase quantity',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.add_circle_outline,
                                            ),
                                            onPressed: () => cart.setQuantity(
                                              item.productId,
                                              item.quantity + 1,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove',
                                  color: Theme.of(context).colorScheme.error,
                                  onPressed: () => cart.remove(item.productId),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Subtotal',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text('₱${subtotal.toStringAsFixed(0)}'),
                        ],
                      ),
                      if (hasUnavailableItem) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Remove unavailable products before checkout.',
                          style: TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: hasUnavailableItem
                            ? null
                            : () => Navigator.pushNamed(
                                context,
                                AppRoutes.checkout,
                              ),
                        child: const Text('Proceed to Checkout'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: const CustomerNavigationBar(selectedIndex: 2),
    );
  }
}
