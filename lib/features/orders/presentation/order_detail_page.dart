import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/order.dart';
import '../providers/order_provider.dart';

class OrderDetailPage extends StatelessWidget {
  final String orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: StreamBuilder<Order?>(
        stream: context.read<OrderProvider>().watchOrder(orderId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final order = snapshot.data;
          if (order == null) {
            return const Center(child: Text('Order not found'));
          }
          return _Body(order: order);
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final Order order;

  const _Body({required this.order});

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.id,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  order.createdLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Order status', style: titleStyle),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: StreamBuilder<List<OrderStatusHistory>>(
              stream: context.read<OrderProvider>().watchStatusHistory(
                order.id,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(
                    'Unable to load status history: ${snapshot.error}',
                  );
                }
                return _Timeline(
                  order: order,
                  history: snapshot.data ?? const [],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Items', style: titleStyle),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (var index = 0; index < order.items.length; index++) ...[
                if (index > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFE0F3FC),
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        child: const Icon(Icons.water_drop_outlined),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${order.items[index].name} · ${order.items[index].sizeLabel}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text('Quantity: ${order.items[index].quantity}'),
                            if (order.items[index].containerQuantity > 0)
                              Text(
                                '${order.items[index].containerQuantity} new ${order.items[index].containerLabel}${order.items[index].containerQuantity == 1 ? '' : 's'}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '₱${order.items[index].subtotal.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _row('Subtotal', order.total - order.fee),
                _row('Delivery charge', order.fee),
                const Divider(height: 18),
                _row('Total amount', order.total, bold: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Payment', style: titleStyle),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _text('Method', order.paymentMethod),
                _text('Status', order.paymentStatus),
                _text('Paid', '₱${order.paidAmount.toStringAsFixed(0)}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(order.fulfillment, style: titleStyle),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: order.fulfillment == 'Delivery'
                ? Column(
                    children: [
                      _text('Address', order.deliveryAddress),
                      _text('Recipient', order.recipientName),
                      _text('Phone', order.recipientPhone),
                      if (order.deliverySlotId.isNotEmpty)
                        _text(
                          'Schedule',
                          order.deliverySlotId.replaceAll('-', ' '),
                        ),
                    ],
                  )
                : const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Pick up at the station'),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, double value, {bool bold = false}) {
    final style = bold
        ? TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)
        : null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text('PHP ${value.toStringAsFixed(2)}', style: style),
      ],
    );
  }

  Widget _text(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 90, child: Text(label)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  final Order order;
  final List<OrderStatusHistory> history;

  const _Timeline({required this.order, required this.history});

  @override
  Widget build(BuildContext context) {
    if (order.orderStatus == 'Cancelled') {
      return Row(
        children: [
          Icon(Icons.cancel, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 8),
          const Text('Cancelled'),
        ],
      );
    }

    final steps = order.timelineStatuses;
    final current = steps.indexOf(order.status ?? OrderStatus.pending);
    final historyByStatus = {for (final item in history) item.toStatus: item};

    return Column(
      children: List.generate(steps.length, (i) {
        final done = i <= current;
        final label = steps[i].label;
        final entry =
            historyByStatus[label] ??
            (label == 'On Delivery'
                ? historyByStatus['Out for Delivery']
                : null);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              child: Column(
                children: [
                  Icon(
                    done ? Icons.check_circle : Icons.circle_outlined,
                    size: 18,
                    color: done
                        ? Colors.green.shade700
                        : const Color(0xFFBCD1DC),
                  ),
                  if (i < steps.length - 1)
                    Container(
                      width: 2,
                      height: 24,
                      color: done
                          ? Colors.green.shade200
                          : const Color(0xFFDCEBF2),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1, bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: i == current ? FontWeight.w700 : null,
                          color: done
                              ? const Color(0xFF17364D)
                              : const Color(0xFF708899),
                        ),
                      ),
                    ),
                    if (done && entry?.changedAt != null)
                      Text(
                        '${entry!.changedAt!.month}/${entry.changedAt!.day}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
