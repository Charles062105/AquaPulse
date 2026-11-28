import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../models/product.dart';
import '../../cart/providers/cart_provider.dart';
import '../providers/product_provider.dart';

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
        catalogProducts.any((candidate) => candidate.id == widget.product.id)
        ? catalogProducts.firstWhere(
            (candidate) => candidate.id == widget.product.id,
          )
        : widget.product;
    final total = currentProduct.price * _quantity;

    return Scaffold(
      appBar: AppBar(title: const Text('Product details')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Container(
            height: 154,
            decoration: BoxDecoration(
              color: const Color(0xFFE0F3FC),
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.antiAlias,
            child: currentProduct.imageUrl.isEmpty
                ? Icon(
                    Icons.water_drop_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 64,
                  )
                : Image.network(
                    currentProduct.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.water_drop_rounded,
                      color: Theme.of(context).colorScheme.primary,
                      size: 64,
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          Text(
            currentProduct.name,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            currentProduct.description.isEmpty
                ? '${currentProduct.sizeLabel} of clean, refreshing water for your home or office.'
                : currentProduct.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '₱${currentProduct.price.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                currentProduct.isOrderable ? Icons.check_circle : Icons.cancel,
                color: currentProduct.isOrderable ? Colors.green : Colors.grey,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                currentProduct.isOrderable ? 'Available' : 'Unavailable',
                style: TextStyle(
                  color: currentProduct.isOrderable
                      ? Colors.green
                      : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                  Text('$_quantity'),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal'),
                  Text(
                    '₱${total.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: currentProduct.isOrderable
                ? () => _addToCart(context, currentProduct)
                : null,
            child: const Text('Add to Cart'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.cart),
            child: const Text('Continue to Checkout'),
          ),
        ],
      ),
    );
  }

  void _addToCart(BuildContext context, Product product) {
    final cart = context.read<CartProvider>();
    final existingQuantity = cart.quantities[product.id];
    if (existingQuantity == null) {
      if (!cart.add(product.id)) {
        _showCartLimit(context);
        return;
      }
    }
    cart.setQuantity(product.id, (existingQuantity ?? 0) + _quantity);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${product.name} added to cart.')));
  }

  void _showCartLimit(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Maximum of 3 different products per order.'),
      ),
    );
  }
}
