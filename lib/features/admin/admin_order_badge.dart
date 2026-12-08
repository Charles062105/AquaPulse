import 'package:material_ui/material_ui.dart';

import 'package:aquera/core/models/order.dart';

class AdminOrderBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  const AdminOrderBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  factory AdminOrderBadge.fulfillment(String fulfillment) {
    final isPickup = fulfillment == 'Pickup';
    return AdminOrderBadge(
      label: fulfillment,
      backgroundColor: isPickup
          ? Colors.purple.shade100
          : Colors.indigo.shade100,
      foregroundColor: isPickup
          ? Colors.purple.shade900
          : Colors.indigo.shade900,
    );
  }

  factory AdminOrderBadge.status(Order order) {
    final colors = switch (order.status) {
      OrderStatus.pending => (Colors.amber.shade100, Colors.amber.shade900),
      OrderStatus.confirmed => (Colors.blue.shade100, Colors.blue.shade900),
      OrderStatus.preparing => (
        Colors.deepOrange.shade100,
        Colors.deepOrange.shade900,
      ),
      OrderStatus.readyForPickup => (
        Colors.teal.shade100,
        Colors.teal.shade900,
      ),
      OrderStatus.onDelivery => (
        Colors.blueGrey.shade100,
        Colors.blueGrey.shade900,
      ),
      OrderStatus.delivered => (Colors.green.shade100, Colors.green.shade900),
      OrderStatus.cancelled => (Colors.red.shade100, Colors.red.shade900),
      null => (Colors.grey.shade200, Colors.grey.shade900),
    };
    return AdminOrderBadge(
      label: order.displayStatus,
      backgroundColor: colors.$1,
      foregroundColor: colors.$2,
    );
  }

  factory AdminOrderBadge.paymentStatus(String status) {
    final isPaid = status == 'Paid';
    final isUnpaid = status == 'Unpaid';
    return AdminOrderBadge(
      label: status,
      backgroundColor: isPaid
          ? Colors.green.shade100
          : isUnpaid
          ? Colors.orange.shade100
          : Colors.grey.shade200,
      foregroundColor: isPaid
          ? Colors.green.shade900
          : isUnpaid
          ? Colors.orange.shade900
          : Colors.grey.shade900,
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: foregroundColor, fontWeight: FontWeight.w600),
    ),
  );
}
