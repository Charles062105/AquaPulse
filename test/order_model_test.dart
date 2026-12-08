import 'package:aquera/core/models/order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Order order({String fulfillment = 'Delivery', String status = 'Pending'}) =>
      Order(
        id: 'AQ-20261122-abcdefghijklmnopqrst',
        userId: 'customer-1',
        items: const [
          OrderItem(
            productId: 'water-1',
            name: 'Purified water',
            size: '5-gallon',
            unitPrice: 25,
            quantity: 2,
          ),
        ],
        fulfillment: fulfillment,
        fee: 0,
        total: 50,
        paymentMethod: fulfillment == 'Delivery'
            ? 'Cash on Delivery'
            : 'Cash on Pickup',
        orderStatus: status,
      );

  test('uses the customer-facing delivery label', () {
    expect(order(status: 'Out for Delivery').displayStatus, 'On Delivery');
    expect(OrderStatus.normalizeLabel('Out for Delivery'), 'On Delivery');
  });

  test('normalizes legacy status history labels', () {
    const history = OrderStatusHistory(
      id: 'history-1',
      fromStatus: 'Preparing',
      toStatus: 'Out for Delivery',
      changedBy: 'admin-1',
      changedAt: null,
    );

    expect(history.normalizedFromStatus, 'Preparing');
    expect(history.normalizedToStatus, 'On Delivery');
  });

  test('preserves size and purchased-container snapshots', () {
    const item = OrderItem(
      productId: 'water-1',
      name: 'Purified Water Refill',
      size: '5-gallon',
      unitPrice: 25,
      quantity: 2,
      containerQuantity: 1,
      containerUnitPrice: 150,
    );

    final restored = OrderItem.fromMap(item.toMap());

    expect(restored.sizeLabel, '5-gallon refill');
    expect(restored.containerQuantity, 1);
    expect(restored.containerSubtotal, 150);
    expect(restored.subtotal, 200);
  });

  test('serializes required unpaid payment fields for Firestore rules', () {
    final data = order().toMap();

    expect(data['paymentStatus'], 'Unpaid');
    expect(data['paidAmount'], 0);
  });

  test('rejects malformed quantities and non-finite order item amounts', () {
    const item = OrderItem(
      productId: 'water-1',
      name: 'Purified water',
      size: '5-gallon',
      unitPrice: 25,
      quantity: 1,
    );
    final data = item.toMap();

    expect(
      () => OrderItem.fromMap({...data, 'quantity': 0}),
      throwsFormatException,
    );
    expect(
      () => OrderItem.fromMap({...data, 'unitPrice': double.nan}),
      throwsFormatException,
    );
  });

  test('accepts only valid lifecycle transitions for the fulfillment type', () {
    expect(order().canTransitionTo(OrderStatus.confirmed), isTrue);
    expect(
      order(status: 'Preparing').canTransitionTo(OrderStatus.onDelivery),
      isTrue,
    );
    expect(
      order(
        fulfillment: 'Pickup',
        status: 'Preparing',
      ).canTransitionTo(OrderStatus.onDelivery),
      isFalse,
    );
    expect(
      order(status: 'Delivered').canTransitionTo(OrderStatus.cancelled),
      isFalse,
    );
    expect(
      order(status: 'Ready for Pickup').canTransitionTo(OrderStatus.delivered),
      isTrue,
    );
    expect(
      order(status: 'On Delivery').canTransitionTo(OrderStatus.cancelled),
      isTrue,
    );
    expect(order(status: 'On Delivery').timelineSteps, contains('On Delivery'));
  });

  test('allows cash confirmation only at handover', () {
    for (final fulfillment in ['Pickup', 'Delivery']) {
      expect(
        order(fulfillment: fulfillment, status: 'Pending').canConfirmCash,
        isFalse,
      );
      expect(
        order(fulfillment: fulfillment, status: 'Confirmed').canConfirmCash,
        isFalse,
      );
      expect(
        order(fulfillment: fulfillment, status: 'Preparing').canConfirmCash,
        isFalse,
      );
    }

    expect(
      order(fulfillment: 'Pickup', status: 'Ready for Pickup').canConfirmCash,
      isTrue,
    );
    expect(
      order(fulfillment: 'Pickup', status: 'Delivered').canConfirmCash,
      isTrue,
    );
    expect(
      order(fulfillment: 'Delivery', status: 'On Delivery').canConfirmCash,
      isTrue,
    );
    expect(
      order(fulfillment: 'Delivery', status: 'Delivered').canConfirmCash,
      isTrue,
    );

    final paid = Order(
      id: 'AQ-20261122-abcdefghijklmnopqrst',
      userId: 'customer-1',
      items: const [],
      fulfillment: 'Delivery',
      fee: 0,
      total: 50,
      paymentMethod: Order.cashOnDelivery,
      orderStatus: 'Delivered',
      paymentStatus: 'Paid',
    );
    expect(paid.canConfirmCash, isFalse);
  });
}
