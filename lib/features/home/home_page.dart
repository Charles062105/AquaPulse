import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/customer_navigation_bar.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/products/product_provider.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void _openCatalog(BuildContext context, {ProductFilter? filter}) {
    final products = context.read<ProductProvider>();
    products.setQuery('');
    if (filter != null) products.setFilter(filter);
    Navigator.pushNamed(context, AppRoutes.products);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    if (profile == null) return const SizedBox.shrink();
    final nameParts = profile.name.trim().split(RegExp(r'\s+'));
    final firstName = nameParts.isNotEmpty && nameParts.first.isNotEmpty
        ? nameParts.first
        : 'there';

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
                'Good day, $firstName 👋',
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
                onTap: () => _openCatalog(context),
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
                      onTap: () => _openCatalog(
                        context,
                        filter: ProductFilter.fiveGallon,
                      ),
                    ),
                    _CategoryChip(
                      label: '1-Gallon',
                      onTap: () => _openCatalog(
                        context,
                        filter: ProductFilter.oneGallon,
                      ),
                    ),
                    _CategoryChip(
                      label: 'Purified',
                      onTap: () =>
                          _openCatalog(context, filter: ProductFilter.purified),
                    ),
                    _CategoryChip(
                      label: '500 mL',
                      onTap: () => _openCatalog(
                        context,
                        filter: ProductFilter.bottle500Ml,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _WelcomeBanner(
                onExplore: () =>
                    _openCatalog(context, filter: ProductFilter.all),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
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
                children: [
                  Expanded(
                    child: Text(
                      'Featured products',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _openCatalog(context, filter: ProductFilter.all),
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
                AppErrorView(
                  title: 'Products are temporarily unavailable.',
                  onRetry: products.reload,
                  asCard: true,
                )
              else if (availableProducts.isEmpty)
                const Card(
                  margin: EdgeInsets.zero,
                  child: AppEmptyView(
                    icon: Icons.water_drop_outlined,
                    title: 'No products are available right now.',
                  ),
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

class _CategoryChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _CategoryChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ActionChip(
      label: Text(label),
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.cardBorder),
      onPressed: onTap,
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
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.productDetail,
          arguments: product,
        ),
        leading: AppProductImage(
          url: product.imageUrl,
          semanticLabel: product.name,
          width: 48,
          height: 48,
          borderRadius: 10,
          iconSize: 24,
        ),
        title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${product.sizeLabel} · ${AppConstants.formatMoney(product.price)} per refill',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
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
                      : 'Cart limit reached: choose up to ${AppConstants.maxDistinctProducts} product types.',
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
