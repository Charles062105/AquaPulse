import 'package:flutter/material.dart';

import 'routes.dart';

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
    onDestinationSelected: (index) {
      if (index == selectedIndex) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(_routes[index], (route) => route.isFirst);
    },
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
