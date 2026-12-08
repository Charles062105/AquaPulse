import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/features/cart/cart_provider.dart';

class CustomerNavigationBar extends StatelessWidget {
  final int selectedIndex;

  const CustomerNavigationBar({super.key, required this.selectedIndex});

  static const _routes = [
    AppRoutes.home,
    AppRoutes.products,
    AppRoutes.cart,
    AppRoutes.orders,
    AppRoutes.profile,
  ];

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().distinctProductCount;
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => navigateTopLevelDestination(
        context,
        routes: _routes,
        index: index,
        selectedIndex: selectedIndex,
      ),
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        const NavigationDestination(
          icon: Icon(Icons.water_drop_outlined),
          selectedIcon: Icon(Icons.water_drop),
          label: 'Products',
        ),
        NavigationDestination(
          icon: Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
          selectedIcon: Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            child: const Icon(Icons.shopping_cart),
          ),
          label: 'Cart',
        ),
        const NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: 'Orders',
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
