import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/admin_navigation_bar.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/features/auth/auth_actions.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/features/admin/admin_order_badge.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AQUÉRA Admin'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => confirmAndSignOut(context),
          ),
        ],
      ),
      bottomNavigationBar: const AdminNavigationBar(selectedIndex: 0),
      body: StreamBuilder<List<Order>>(
        stream: context.read<AdminOrderProvider>().watchOrders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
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
                    const Text(
                      'Dashboard data could not be loaded. Check your connection and try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data!;
          final pickupOrders = orders
              .where((order) => order.fulfillment == 'Pickup')
              .length;
          final deliveryOrders = orders
              .where((order) => order.fulfillment == 'Delivery')
              .length;
          final paidOrders = orders
              .where((order) => order.paymentStatus == 'Paid')
              .length;
          final unpaidOrders = orders
              .where((order) => order.paymentStatus == 'Unpaid')
              .length;
          final paidDelivered = orders
              .where(
                (order) =>
                    order.status == OrderStatus.delivered &&
                    order.paymentStatus == 'Paid',
              )
              .fold<double>(0, (total, order) => total + order.paidAmount);
          final activeOrders = orders.where((order) => !order.isFinal).take(5);
          final adminName =
              context.watch<AuthProvider>().profile?.name ?? 'Administrator';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _AdminWelcomeCard(name: adminName),
              const SizedBox(height: 20),
              Text(
                'Business overview',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _MetricCard(
                    label: 'Total orders',
                    value: '${orders.length}',
                    icon: Icons.receipt_long_outlined,
                  ),
                  _MetricCard(
                    label: 'Pending',
                    value: '${_count(orders, OrderStatus.pending)}',
                    icon: Icons.hourglass_top_rounded,
                    accentColor: Colors.amber.shade900,
                  ),
                  _MetricCard(
                    label: 'In progress',
                    value:
                        '${orders.where((order) => _isInProgress(order.status)).length}',
                    icon: Icons.local_shipping_outlined,
                    accentColor: Colors.blue.shade900,
                  ),
                  _MetricCard(
                    label: 'Delivered',
                    value: '${_count(orders, OrderStatus.delivered)}',
                    icon: Icons.task_alt_rounded,
                    accentColor: Colors.green.shade900,
                  ),
                  _MetricCard(
                    label: 'Cancelled',
                    value: '${_count(orders, OrderStatus.cancelled)}',
                    icon: Icons.cancel_outlined,
                    accentColor: Colors.red.shade900,
                  ),
                  _MetricCard(
                    label: 'Pickup orders',
                    value: '$pickupOrders',
                    icon: Icons.storefront_outlined,
                    accentColor: Colors.purple.shade900,
                  ),
                  _MetricCard(
                    label: 'Delivery orders',
                    value: '$deliveryOrders',
                    icon: Icons.delivery_dining_outlined,
                    accentColor: Colors.indigo.shade900,
                  ),
                  _MetricCard(
                    label: 'Paid orders',
                    value: '$paidOrders',
                    icon: Icons.check_circle_outline,
                    accentColor: Colors.green.shade900,
                  ),
                  _MetricCard(
                    label: 'Unpaid orders',
                    value: '$unpaidOrders',
                    icon: Icons.pending_outlined,
                    accentColor: Colors.orange.shade900,
                  ),
                  _MetricCard(
                    label: 'Paid sales',
                    value: 'PHP ${paidDelivered.toStringAsFixed(2)}',
                    subtitle: 'Delivered and paid orders only',
                    icon: Icons.payments_outlined,
                    wide: true,
                    accentColor: Colors.green.shade900,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recent active orders',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.adminOrders),
                    child: const Text('View all'),
                  ),
                ],
              ),
              if (activeOrders.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.check_circle_outline),
                    title: Text('No active orders'),
                    subtitle: Text('New orders will appear here.'),
                  ),
                )
              else
                ...activeOrders.map(
                  (order) => Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .secondaryContainer,
                        child: const Icon(Icons.receipt_long_outlined),
                      ),
                      title: Text(
                        order.recipientName.isEmpty
                            ? order.id
                            : order.recipientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(order.id),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              AdminOrderBadge.fulfillment(order.fulfillment),
                              AdminOrderBadge.status(order),
                              AdminOrderBadge.paymentStatus(
                                order.paymentStatus,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('PHP ${order.total.toStringAsFixed(2)}'),
                        ],
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminOrderDetail,
                        arguments: order.id,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Text('Management', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              _NavigationTile(
                title: 'Manage orders',
                icon: Icons.receipt_long,
                route: AppRoutes.adminOrders,
              ),
              _NavigationTile(
                title: 'Transaction records',
                icon: Icons.payments_outlined,
                route: AppRoutes.adminTransactions,
              ),
              _NavigationTile(
                title: 'Manage products',
                icon: Icons.water_drop,
                route: AppRoutes.adminProducts,
              ),
              _NavigationTile(
                title: 'Delivery schedules',
                icon: Icons.schedule,
                route: AppRoutes.adminDeliverySlots,
              ),
            ],
          );
        },
      ),
    );
  }

  int _count(List<Order> orders, OrderStatus status) =>
      orders.where((order) => order.status == status).length;

  bool _isInProgress(OrderStatus? status) =>
      status == OrderStatus.confirmed ||
      status == OrderStatus.preparing ||
      status == OrderStatus.readyForPickup ||
      status == OrderStatus.onDelivery;
}

class _AdminWelcomeCard extends StatelessWidget {
  final String name;

  const _AdminWelcomeCard({required this.name});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.primary, colors.secondary],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, $name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Here is what is happening with AQUÉRA today.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimary.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            Icons.dashboard_customize_outlined,
            size: 44,
            color: colors.onPrimary.withValues(alpha: 0.9),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final bool wide;
  final Color? accentColor;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
    this.wide = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final availableWidth = width - 32;
    final columns = availableWidth >= 760
        ? 3
        : availableWidth >= 340
        ? 2
        : 1;
    final cardWidth = wide
        ? availableWidth
        : (availableWidth - (columns - 1) * 12) / columns;
    return SizedBox(
      width: cardWidth,
      child: Card(
        color: accentColor?.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color:
                        accentColor ?? Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700, color: accentColor),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final String route;

  const _NavigationTile({
    required this.title,
    required this.icon,
    required this.route,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.pushNamed(context, route),
    ),
  );
}
