import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/customer_navigation_bar.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/products/product_provider.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final productProvider = context.watch<ProductProvider>();
    final products = {
      for (final product in productProvider.allProducts) product.id: product,
    };
    final catalogLoading =
        productProvider.loading && productProvider.allProducts.isEmpty;
    final subtotal = cart.items.fold<double>(
      0,
      (sum, item) =>
          sum + (products[item.productId]?.price ?? 0) * item.quantity,
    );
    final hasUnavailableItem =
        !catalogLoading &&
        cart.items.any((item) => products[item.productId]?.isOrderable != true);

    return Scaffold(
      appBar: AppBar(title: const Text('Cart and Checkout')),
      body: cart.items.isEmpty
          ? AppEmptyView(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              subtitle: 'Add a water refill to get started.',
              action: FilledButton(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.products),
                child: const Text('Browse water'),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  children: [
                    if (productProvider.loadError != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: AppErrorView(
                          title: 'Could not refresh product catalog.',
                          message: 'Check your connection and retry before checkout.',
                          onRetry: productProvider.reload,
                          asCard: true,
                        ),
                      ),
                    Expanded(
                      child: catalogLoading
                          ? const Center(child: CircularProgressIndicator())
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                12,
                              ),
                              children: [
                                Text(
                                  'Order summary',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 8),
                                ...cart.items.map((item) {
                                  final product = products[item.productId];
                                  final available =
                                      product?.isOrderable == true;
                                  final lineSubtotal =
                                      (product?.price ?? 0) * item.quantity;
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: product == null
                                          ? null
                                          : () => Navigator.pushNamed(
                                              context,
                                              AppRoutes.productDetail,
                                              arguments: product,
                                            ),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          12,
                                          8,
                                          10,
                                        ),
                                        child: Column(
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                AppProductImage(
                                                  url: product?.imageUrl ?? '',
                                                  semanticLabel: product?.name,
                                                  width: 48,
                                                  height: 48,
                                                  borderRadius: 10,
                                                  iconSize: 22,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        product?.name ?? 'Product unavailable',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        product == null ||
                                                                !available
                                                            ? 'This product is no longer available.'
                                                            : '${AppConstants.formatMoney(product.price)} · ${product.sizeLabel}',
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .bodySmall
                                                            ?.copyWith(
                                                              color: !available
                                                                  ? Theme.of(
                                                                          context,
                                                                        )
                                                                        .colorScheme
                                                                        .error
                                                                  : null,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: 'Remove',
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .error,
                                                  onPressed: () => cart.remove(
                                                    item.productId,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                IconButton(
                                                  tooltip: 'Decrease quantity',
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  icon: const Icon(
                                                    Icons.remove_circle_outline,
                                                  ),
                                                  onPressed: item.quantity > 1
                                                      ? () => cart.setQuantity(
                                                          item.productId,
                                                          item.quantity - 1,
                                                        )
                                                      : null,
                                                ),
                                                SizedBox(
                                                  width: 24,
                                                  child: Text(
                                                    '${item.quantity}',
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: 'Increase quantity',
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  icon: const Icon(
                                                    Icons.add_circle_outline,
                                                  ),
                                                  onPressed: () =>
                                                      cart.setQuantity(
                                                        item.productId,
                                                        item.quantity + 1,
                                                      ),
                                                ),
                                                const Spacer(),
                                                if (available)
                                                  Flexible(
                                                    child: Text(
                                                      AppConstants.formatMoney(
                                                        lineSubtotal,
                                                      ),
                                                      textAlign:
                                                          TextAlign.right,
                                                      style: TextStyle(
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .primary,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: const Border(
                          top: BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Subtotal',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Text(
                                  AppConstants.formatMoney(subtotal),
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            if (hasUnavailableItem) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Remove unavailable products before checkout.',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed:
                                  catalogLoading ||
                                      hasUnavailableItem ||
                                      productProvider.loadError != null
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
                    ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: const CustomerNavigationBar(selectedIndex: 2),
    );
  }
}
