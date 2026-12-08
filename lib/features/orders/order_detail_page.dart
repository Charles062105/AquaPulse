import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/core/models/delivery_slot.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/features/orders/order_provider.dart';

class OrderDetailPage extends StatefulWidget {
  final String orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Stream<Order?> _orderStream;

  Stream<Order?> _openStream() =>
      context.read<OrderProvider>().watchOrder(widget.orderId);

  @override
  void initState() {
    super.initState();
    _orderStream = _openStream();
  }

  @override
  void didUpdateWidget(covariant OrderDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId) {
      _orderStream = _openStream();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: StreamBuilder<Order?>(
              stream: _orderStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return AppErrorView(
                    title: 'Order details could not be loaded.',
                    message: 'Check your connection and try again.',
                    onRetry: () => setState(() => _orderStream = _openStream()),
                  );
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
          ),
        ),
      ),
    );
  }
}

class _StatusHistoryPanel extends StatefulWidget {
  final Order order;

  const _StatusHistoryPanel({required this.order});

  @override
  State<_StatusHistoryPanel> createState() => _StatusHistoryPanelState();
}

class _StatusHistoryPanelState extends State<_StatusHistoryPanel> {
  late Stream<List<OrderStatusHistory>> _historyStream;

  Stream<List<OrderStatusHistory>> _openStream() =>
      context.read<OrderProvider>().watchStatusHistory(widget.order.id);

  @override
  void initState() {
    super.initState();
    _historyStream = _openStream();
  }

  @override
  void didUpdateWidget(covariant _StatusHistoryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id) {
      _historyStream = _openStream();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<OrderStatusHistory>>(
    stream: _historyStream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Row(
          children: [
            const Expanded(child: Text('Unable to load order status history.')),
            TextButton(
              onPressed: () => setState(() => _historyStream = _openStream()),
              child: const Text('Retry'),
            ),
          ],
        );
      }
      return _Timeline(order: widget.order, history: snapshot.data ?? const []);
    },
  );
}

class _Body extends StatelessWidget {
  final Order order;

  const _Body({required this.order});

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);
    final colors = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          margin: EdgeInsets.zero,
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
                if (order.createdLabel.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    order.createdLabel,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Order status', style: titleStyle),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _StatusHistoryPanel(order: order),
          ),
        ),
        const SizedBox(height: 16),
        Text('Items', style: titleStyle),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (var index = 0; index < order.items.length; index++) ...[
                if (index > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 250,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.imageSurface,
                              foregroundColor: colors.primary,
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
                                  Text(
                                    'Quantity: ${order.items[index].quantity}',
                                  ),
                                  if (order.items[index].containerQuantity > 0)
                                    Text(
                                      '${order.items[index].containerQuantity} new ${order.items[index].containerLabel}${order.items[index].containerQuantity == 1 ? '' : 's'}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppConstants.formatMoney(order.items[index].subtotal),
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
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                AppAmountRow(
                  label: 'Subtotal',
                  amount: order.total - order.fee,
                ),
                AppAmountRow(label: 'Delivery charge', amount: order.fee),
                const Divider(height: 18),
                AppAmountRow(
                  label: 'Total amount',
                  amount: order.total,
                  bold: true,
                  color: colors.primary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Payment', style: titleStyle),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                AppDetailRow(
                  label: 'Method',
                  value: order.paymentMethod,
                  labelWidth: 90,
                ),
                AppDetailRow(
                  label: 'Status',
                  value: order.paymentStatus,
                  labelWidth: 90,
                ),
                AppDetailRow(
                  label: 'Paid',
                  value: AppConstants.formatMoney(order.paidAmount),
                  labelWidth: 90,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(order.fulfillment, style: titleStyle),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: order.fulfillment == 'Delivery'
                ? Column(
                    children: [
                      AppDetailRow(
                        label: 'Address',
                        value: order.deliveryAddress,
                        labelWidth: 90,
                      ),
                      AppDetailRow(
                        label: 'Recipient',
                        value: order.recipientName,
                        labelWidth: 90,
                      ),
                      AppDetailRow(
                        label: 'Phone',
                        value: order.recipientPhone,
                        labelWidth: 90,
                      ),
                      if (order.deliverySlotId.isNotEmpty)
                        AppDetailRow(
                          label: 'Schedule',
                          value: DeliverySlot.scheduleLabel(
                            order.deliverySlotId,
                          ),
                          labelWidth: 90,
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
    final historyByStatus = {
      for (final item in history) item.normalizedToStatus: item,
    };

    return Column(
      children: List.generate(steps.length, (i) {
        final done = i <= current;
        final label = steps[i].label;
        final entry = historyByStatus[label];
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
                          : AppColors.cardBorder,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1, bottom: 10),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 4,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: i == current ? FontWeight.w700 : null,
                        color: done ? AppColors.inkDark : AppColors.inkMuted,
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
