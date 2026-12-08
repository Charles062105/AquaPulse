import 'package:material_ui/material_ui.dart';

import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/routes.dart';

class AdminNavigationBar extends StatelessWidget {
  final int selectedIndex;

  const AdminNavigationBar({super.key, required this.selectedIndex});

  static const _routes = [
    AppRoutes.admin,
    AppRoutes.adminOrders,
    AppRoutes.adminTransactions,
    AppRoutes.adminProducts,
    AppRoutes.adminDeliverySlots,
  ];

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selectedIndex,
    onDestinationSelected: (index) => navigateTopLevelDestination(
      context,
      routes: _routes,
      index: index,
      selectedIndex: selectedIndex,
    ),
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Overview',
      ),
      NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long),
        label: 'Orders',
      ),
      NavigationDestination(
        icon: Icon(Icons.payments_outlined),
        selectedIcon: Icon(Icons.payments),
        label: 'Payments',
      ),
      NavigationDestination(
        icon: Icon(Icons.water_drop_outlined),
        selectedIcon: Icon(Icons.water_drop),
        label: 'Products',
      ),
      NavigationDestination(
        icon: Icon(Icons.schedule_outlined),
        selectedIcon: Icon(Icons.schedule),
        label: 'Slots',
      ),
    ],
  );
}
