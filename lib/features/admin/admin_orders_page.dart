import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/admin_navigation_bar.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/features/admin/admin_order_badge.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  String _query = '';
  OrderStatus? _status;
  late final Stream<List<Order>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = context.read<AdminOrderProvider>().watchOrders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      bottomNavigationBar: const AdminNavigationBar(selectedIndex: 1),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                labelText: 'Search order or customer UID',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<OrderStatus?>(
              key: const ValueKey('admin-order-status-filter'),
              initialValue: _status,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filter by status',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<OrderStatus?>(
                  value: null,
                  child: Text('All statuses'),
                ),
                ...OrderStatus.values.map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Text(status.label),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _status = value),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Order>>(
              stream: _orders,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off_outlined, size: 40),
                          const SizedBox(height: 12),
                          const Text(
                            'Orders could not be loaded. Check your connection and account permissions.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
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
                final orders = snapshot.data!
                    .where((order) {
                      final matchesQuery =
                          _query.isEmpty ||
                          order.id.toLowerCase().contains(_query) ||
                          order.userId.toLowerCase().contains(_query) ||
                          order.recipientName.toLowerCase().contains(_query);
                      return matchesQuery &&
                          (_status == null || order.status == _status);
                    })
                    .toList(growable: false);
                if (orders.isEmpty) {
                  return const Center(child: Text('No matching orders.'));
                }
                return ListView.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return ListTile(
                      title: Text(order.id),
                      isThreeLine: true,
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              AdminOrderBadge.fulfillment(order.fulfillment),
                              AdminOrderBadge.status(order),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('PHP ${order.total.toStringAsFixed(2)}'),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminOrderDetail,
                        arguments: order.id,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
