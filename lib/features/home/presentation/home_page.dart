import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/customer_navigation_bar.dart';
import '../../../app/routes.dart';
import '../../../models/product.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../products/providers/product_provider.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile!;
    final products = context.watch<ProductProvider>();
    final availableProducts = products.allProducts
        .where((product) => product.isOrderable)
        .take(3)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.water_drop_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'AQUÉRA',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.profile),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text(
                'Good day, ${profile.name.split(' ').first} 👋',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Stay refreshed with your next refill.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                readOnly: true,
                onTap: () => Navigator.pushNamed(context, AppRoutes.products),
                decoration: const InputDecoration(
                  hintText: 'Search water products',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _CategoryChip(
                      label: '5-Gallon',
                      filter: ProductFilter.fiveGallon,
                    ),
                    _CategoryChip(
                      label: '1-Gallon',
                      filter: ProductFilter.oneGallon,
                    ),
                    const _CategoryChip(
                      label: 'Purified',
                      filter: ProductFilter.purified,
                    ),
                    const _CategoryChip(
                      label: '500 mL',
                      filter: ProductFilter.bottle500Ml,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _WelcomeBanner(
                onExplore: () =>
                    Navigator.pushNamed(context, AppRoutes.products),
              ),
              const SizedBox(height: 16),
              Text(
                'Quick services',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.water_drop_outlined,
                      title: 'Water Refill',
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.products),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.delivery_dining_outlined,
                      title: 'Home Delivery',
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.products),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: const Text('My Orders'),
                  subtitle: const Text('View your order history'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.orders),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Featured products',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.products),
                    child: const Text('View all'),
                  ),
                ],
              ),
              if (products.loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (products.loadError != null)
                _HomeMessage(
                  icon: Icons.cloud_off_outlined,
                  message: 'Products are temporarily unavailable.',
                  onRetry: products.reload,
                )
              else if (availableProducts.isEmpty)
                const _HomeMessage(
                  icon: Icons.water_drop_outlined,
                  message: 'No products are available right now.',
                )
              else
                ...availableProducts.map(
                  (product) => _FeaturedProductCard(product: product),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const CustomerNavigationBar(selectedIndex: 0),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  final VoidCallback onExplore;

  const _WelcomeBanner({required this.onExplore});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Clean Water.\nDelivered to You!',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Quality water for your home, whenever you need it.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimary.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: onExplore,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onPrimary,
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Browse water'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.water_drop_rounded,
            size: 64,
            color: colors.onPrimary.withValues(alpha: 0.9),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            children: [
              Icon(
                icon,
                color: Theme.of(context).colorScheme.primary,
                size: 23,
              ),
              const SizedBox(height: 6),
              Text(title, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final ProductFilter filter;

  const _CategoryChip({required this.label, required this.filter});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ActionChip(
      label: Text(label),
      backgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFDCEBF2)),
      onPressed: () {
        context.read<ProductProvider>().setFilter(filter);
        Navigator.pushNamed(context, AppRoutes.products);
      },
    ),
  );
}

class _FeaturedProductCard extends StatelessWidget {
  final Product product;

  const _FeaturedProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: product.imageUrl.isEmpty
            ? const CircleAvatar(child: Icon(Icons.water_drop_outlined))
            : ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  product.imageUrl,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.water_drop_outlined),
                ),
              ),
        title: Text(product.name),
        subtitle: Text(
          '${product.sizeLabel} · PHP ${product.price.toStringAsFixed(2)} per refill',
        ),
        trailing: IconButton.filledTonal(
          tooltip: 'Add ${product.name} to cart',
          onPressed: () {
            final added = cart.add(product.id);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  added
                      ? '${product.name} added to cart.'
                      : 'Cart limit reached: choose up to 3 product types.',
                ),
              ),
            );
          },
          icon: const Icon(Icons.add_shopping_cart),
        ),
      ),
    );
  }
}

class _HomeMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  const _HomeMessage({required this.icon, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
