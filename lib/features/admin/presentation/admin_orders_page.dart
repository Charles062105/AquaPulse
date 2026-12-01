import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/admin_navigation_bar.dart';
import '../../../app/routes.dart';
import '../../../models/order.dart';
import '../providers/admin_order_provider.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  String _query = '';
  OrderStatus? _status;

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
              initialValue: _status,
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
              stream: context.read<AdminOrderProvider>().watchOrders(),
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
                      subtitle: Text(
                        '${order.fulfillment} · ${order.displayStatus} · '
                        'PHP ${order.total.toStringAsFixed(2)}',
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
