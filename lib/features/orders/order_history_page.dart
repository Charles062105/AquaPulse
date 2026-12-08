import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/customer_navigation_bar.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/orders/order_provider.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  String _statusFilter = 'All';
  String? _uid;
  Stream<List<Order>>? _ordersStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.watch<AuthProvider>().user?.uid;
    if (uid != _uid) {
      _uid = uid;
      _ordersStream = uid == null
          ? null
          : context.read<OrderProvider>().watchUserOrders(uid);
    }
  }

  void _retry() {
    final uid = _uid;
    if (uid == null) return;
    setState(() {
      _ordersStream = context.read<OrderProvider>().watchUserOrders(uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ordersStream = _ordersStream;

    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: ordersStream == null
          ? const Center(child: Text('Please log in'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: StreamBuilder<List<Order>>(
                  stream: ordersStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return AppErrorView(
                        title: 'Your orders could not be loaded.',
                        message: 'Check your connection and try again.',
                        onRetry: _retry,
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final orders = snapshot.data!;
                    final visibleOrders = orders
                        .where(
                          (order) =>
                              _statusFilter == 'All' ||
                              order.displayStatus == _statusFilter,
                        )
                        .toList(growable: false);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                          child: Text(
                            'Keep track of your water refills.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                          child: Row(
                            children:
                                [
                                  'All',
                                  'Pending',
                                  'Confirmed',
                                  'Preparing',
                                  'Ready for Pickup',
                                  'On Delivery',
                                  'Delivered',
                                  'Cancelled',
                                ].map((status) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(status),
                                      selected: _statusFilter == status,
                                      onSelected: (_) => setState(
                                        () => _statusFilter = status,
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                        Expanded(
                          child: visibleOrders.isEmpty
                              ? AppEmptyView(
                                  icon: Icons.receipt_long_outlined,
                                  title: orders.isEmpty
                                      ? 'No orders yet'
                                      : 'No $_statusFilter orders',
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    16,
                                  ),
                                  itemCount: visibleOrders.length,
                                  itemBuilder: (context, index) {
                                    final order = visibleOrders[index];
                                    return _OrderCard(
                                      order: order,
                                      onTap: () => Navigator.pushNamed(
                                        context,
                                        AppRoutes.orderDetail,
                                        arguments: order.id,
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
      bottomNavigationBar: const CustomerNavigationBar(selectedIndex: 3),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = switch (order.status) {
      OrderStatus.delivered => Colors.green.shade700,
      OrderStatus.cancelled => colorScheme.error,
      _ => const Color(0xFFB2673B),
    };
    final itemSummary = order.items
        .map((item) => '${item.quantity} × ${item.name}')
        .join(', ');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 8,
                spacing: 8,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      order.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      order.displayStatus,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                order.createdLabel.isEmpty
                    ? order.fulfillment
                    : '${order.createdLabel} · ${order.fulfillment}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              if (itemSummary.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  itemSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Text(
                    AppConstants.formatMoney(order.total),
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View details',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
