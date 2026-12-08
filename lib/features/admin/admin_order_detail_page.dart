import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_dialogs.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/orders/order_provider.dart';
import 'package:aquera/features/delivery/delivery_slot_provider.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';

class AdminOrderDetailPage extends StatefulWidget {
  final String orderId;

  const AdminOrderDetailPage({super.key, required this.orderId});

  @override
  State<AdminOrderDetailPage> createState() => _AdminOrderDetailPageState();
}

class _AdminOrderDetailPageState extends State<AdminOrderDetailPage> {
  late Stream<Order?> _orderStream;

  Stream<Order?> _openStream() =>
      context.read<OrderProvider>().watchOrder(widget.orderId);

  @override
  void initState() {
    super.initState();
    _orderStream = _openStream();
  }

  @override
  void didUpdateWidget(covariant AdminOrderDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId) {
      _orderStream = _openStream();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order management')),
      body: StreamBuilder<Order?>(
        stream: _orderStream,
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
                      'Unable to load this order. Check your connection and try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () =>
                          setState(() => _orderStream = _openStream()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          // hasData is false for a null value, so check the connection state.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final order = snapshot.data;
          if (order == null) {
            return const Center(child: Text('Order not found.'));
          }
          return _OrderManagementBody(order: order);
        },
      ),
    );
  }
}

class _OrderManagementBody extends StatefulWidget {
  final Order order;

  const _OrderManagementBody({required this.order});

  @override
  State<_OrderManagementBody> createState() => _OrderManagementBodyState();
}

class _OrderManagementBodyState extends State<_OrderManagementBody> {
  late Future<AppUser?> _profileFuture;

  Future<AppUser?> _loadProfile() => context
      .read<AdminOrderProvider>()
      .getCustomerProfile(widget.order.userId);

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  @override
  void didUpdateWidget(covariant _OrderManagementBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.userId != widget.order.userId) {
      _profileFuture = _loadProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final admin = context.watch<AdminOrderProvider>();
    final adminUid = context.watch<AuthProvider>().user?.uid ?? '';
    final deliverySlots = context.watch<DeliverySlotProvider>();
    final nextStatuses = OrderStatus.values
        .where(
          (status) =>
              order.canTransitionTo(status) &&
              (status != OrderStatus.cancelled ||
                  order.paymentStatus != 'Paid'),
        )
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(order.id, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _detail('Status', order.displayStatus),
        _detail('Payment status', order.paymentStatus),
        _detail('Payment method', order.paymentMethod),
        _detail('Fulfillment', order.fulfillment),
        _detail('Total', 'PHP ${order.total.toStringAsFixed(2)}'),
        _detail('Paid amount', 'PHP ${order.paidAmount.toStringAsFixed(2)}'),
        FutureBuilder<AppUser?>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Unable to load customer profile.'),
                  TextButton(
                    onPressed: () =>
                        setState(() => _profileFuture = _loadProfile()),
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            // hasData is false for null, so check the connection state.
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            final customer = snapshot.data;
            if (customer == null) {
              return const Text('Customer profile missing.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Customer',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                _detail('Name', customer.name),
                _detail('Email', customer.email),
                _detail('Phone', customer.phone),
              ],
            );
          },
        ),
        if (order.fulfillment == 'Delivery') ...[
          const SizedBox(height: 16),
          Text('Delivery', style: Theme.of(context).textTheme.titleMedium),
          _detail('Recipient', order.recipientName),
          _detail('Phone', order.recipientPhone),
          _detail('Address', order.deliveryAddress),
          _detail(
            'Schedule',
            _deliverySlotLabel(deliverySlots, order.deliverySlotId),
          ),
        ],
        const SizedBox(height: 16),
        Text('Items', style: Theme.of(context).textTheme.titleMedium),
        ...order.items.map(
          (item) => ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${item.name} · ${item.sizeLabel} × ${item.quantity}'),
            subtitle: Text(
              'Refill PHP ${item.unitPrice.toStringAsFixed(2)} each'
              '${item.containerQuantity == 0 ? '' : '\n${item.containerQuantity} new ${item.containerLabel}${item.containerQuantity == 1 ? '' : 's'} at PHP ${item.containerUnitPrice.toStringAsFixed(2)} each'}',
            ),
            trailing: Text('PHP ${item.subtotal.toStringAsFixed(2)}'),
          ),
        ),
        if (nextStatuses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Update order status',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ...nextStatuses.map(
            (status) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: status == OrderStatus.delivered
                  ? FilledButton.icon(
                      onPressed: admin.busy
                          ? null
                          : () => _changeStatus(context, status, adminUid),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Mark as delivered'),
                    )
                  : OutlinedButton(
                      onPressed: admin.busy
                          ? null
                          : () => _changeStatus(context, status, adminUid),
                      child: Text(status.label),
                    ),
            ),
          ),
        ],
        if (order.paymentStatus == 'Paid' &&
            order.canTransitionTo(OrderStatus.cancelled))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Cancellation is unavailable for paid orders until the refund and audit workflow is implemented.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (order.canConfirmCash) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: admin.busy ? null : () => _markPaid(context, adminUid),
            child: admin.busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Confirm cash received'),
          ),
        ],
        if (admin.error != null) ...[
          const SizedBox(height: 12),
          Text(
            admin.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }

  Future<void> _changeStatus(
    BuildContext context,
    OrderStatus status,
    String adminUid,
  ) async {
    if (adminUid.isEmpty) {
      _showMessage(context, 'You must be signed in as an administrator.');
      return;
    }
    if (status == OrderStatus.delivered) {
      final confirmed = await showConfirmationDialog(
        context,
        title: 'Mark order as delivered?',
        message: 'Confirm that this order has been handed over to the customer. This action will be recorded in the admin audit log.',
        confirmLabel: 'Confirm delivery',
      );
      if (!confirmed || !context.mounted) return;
    } else if (status == OrderStatus.cancelled) {
      final confirmed = await showConfirmationDialog(
        context,
        title: 'Cancel this order?',
        message: 'This will cancel the order and cannot be undone. The action will be recorded in the admin audit log.',
        confirmLabel: 'Yes, cancel order',
      );
      if (!confirmed || !context.mounted) return;
    }
    final success = await context.read<AdminOrderProvider>().transitionStatus(
      orderId: widget.order.id,
      nextStatus: status,
      adminUid: adminUid,
    );
    if (!context.mounted) return;
    _showResult(context, success, 'Order status updated.');
  }

  Future<void> _markPaid(BuildContext context, String adminUid) async {
    if (adminUid.isEmpty) {
      _showMessage(context, 'You must be signed in as an administrator.');
      return;
    }
    final success = await context
        .read<AdminOrderProvider>()
        .markCashPaymentPaid(orderId: widget.order.id, adminUid: adminUid);
    if (!context.mounted) return;
    _showResult(context, success, 'Cash payment recorded.');
  }

  void _showResult(BuildContext context, bool success, String successMessage) {
    final message = success
        ? successMessage
        : context.read<AdminOrderProvider>().error ??
              'The action could not be completed.';
    _showMessage(context, message);
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _deliverySlotLabel(DeliverySlotProvider provider, String slotId) {
    if (slotId.isEmpty) return 'Not set';
    for (final slot in provider.slots) {
      if (slot.id == slotId) {
        return '${slot.dateLabel} at ${slot.timeLabel}';
      }
    }
    return slotId;
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Text(label)),
        Expanded(child: Text(value)),
      ],
    ),
  );
}
