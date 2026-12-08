import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/products/product_provider.dart';

class ProductDetailPage extends StatefulWidget {
  final Product product;

  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final catalogProducts = context.watch<ProductProvider>().allProducts;
    final currentProduct =
        catalogProducts
            .where((candidate) => candidate.id == widget.product.id)
            .firstOrNull ??
        widget.product;
    final total = currentProduct.price * _quantity;

    return Scaffold(
      appBar: AppBar(title: const Text('Product details')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              children: [
                AppProductImage(
                  url: currentProduct.imageUrl,
                  semanticLabel: currentProduct.name,
                  height: 180,
                  borderRadius: 20,
                  iconSize: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  currentProduct.name,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  currentProduct.description.isEmpty
                      ? '${currentProduct.sizeLabel} of clean, refreshing water for your home or office.'
                      : currentProduct.description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      AppConstants.formatMoney(currentProduct.price),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          currentProduct.isOrderable
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: currentProduct.isOrderable
                              ? Colors.green.shade700
                              : Colors.grey,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          currentProduct.isOrderable
                              ? 'Available'
                              : 'Unavailable',
                          style: TextStyle(
                            color: currentProduct.isOrderable
                                ? Colors.green.shade700
                                : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (currentProduct.containerPrice != null &&
                    currentProduct.containerPrice! > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'New ${currentProduct.containerLabel} (if needed): ${AppConstants.formatMoney(currentProduct.containerPrice!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Quantity',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Decrease quantity',
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        SizedBox(
                          width: 28,
                          child: Text(
                            '$_quantity',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Increase quantity',
                          onPressed: _quantity < 99
                              ? () => setState(() => _quantity++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: AppAmountRow(
                      label: 'Subtotal',
                      amount: total,
                      bold: true,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: currentProduct.isOrderable
                      ? () => _addToCart(context, currentProduct)
                      : null,
                  child: const Text('Add to Cart'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.cart),
                  child: const Text('View cart'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _addToCart(BuildContext context, Product product) {
    final cart = context.read<CartProvider>();
    final existingQuantity = cart.quantities[product.id];
    if (existingQuantity == null && !cart.add(product.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Maximum of ${AppConstants.maxDistinctProducts} different products per order.',
          ),
        ),
      );
      return;
    }
    cart.setQuantity(product.id, (existingQuantity ?? 0) + _quantity);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${product.name} added to cart.')));
  }
}
