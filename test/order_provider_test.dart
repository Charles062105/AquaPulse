import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:aquera/features/orders/order_provider.dart';
import 'package:aquera/core/models/cart_item.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/services/firestore_order_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('duplicate order submissions do not call the service twice', () async {
    final service = _PendingOrderService();
    final provider = OrderProvider(service: service);
    addTearDown(provider.dispose);

    final firstSubmission = provider.createOrder(
      userId: 'customer-1',
      cartItems: const [CartItem(productId: 'water-1', quantity: 1)],
      newContainerCounts: const {'water-1': 0},
      fulfillment: 'Pickup',
      paymentMethod: Order.cashOnPickup,
    );
    final duplicateSubmission = provider.createOrder(
      userId: 'customer-1',
      cartItems: const [CartItem(productId: 'water-1', quantity: 1)],
      newContainerCounts: const {'water-1': 0},
      fulfillment: 'Pickup',
      paymentMethod: Order.cashOnPickup,
    );

    expect(await duplicateSubmission, isNull);
    expect(service.createOrderCalls, 1);
    expect(provider.submitting, isTrue);

    service.completer.complete(
      const Order(
        id: 'AQ-20261129-order',
        userId: 'customer-1',
        items: [],
        fulfillment: 'Pickup',
        fee: 0,
        total: 0,
        paymentMethod: Order.cashOnPickup,
      ),
    );
    expect(await firstSubmission, isNotNull);
    expect(provider.submitting, isFalse);
  });

  test('permission-denied order failures show an actionable message', () async {
    final service = _FailingOrderService();
    final provider = OrderProvider(service: service);
    addTearDown(provider.dispose);

    final order = await provider.createOrder(
      userId: 'customer-1',
      cartItems: const [CartItem(productId: 'water-1', quantity: 1)],
      newContainerCounts: const {'water-1': 0},
      fulfillment: 'Pickup',
      paymentMethod: Order.cashOnPickup,
    );

    expect(order, isNull);
    expect(provider.error, contains('Firestore authorization failed'));
  });
}

class _FailingOrderService implements FirestoreOrderService {
  @override
  Future<Order> createOrder({
    required String userId,
    required List<CartItem> cartItems,
    required Map<String, int> newContainerCounts,
    required String fulfillment,
    required String paymentMethod,
    String deliveryAddress = '',
    String recipientName = '',
    String recipientPhone = '',
    String deliverySlotId = '',
  }) {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
      message: 'The caller does not have permission to execute the specified operation.',
    );
  }

  @override
  Stream<Order?> watchOrder(String orderId) => const Stream.empty();

  @override
  Stream<List<OrderStatusHistory>> watchStatusHistory(String orderId) =>
      const Stream.empty();

  @override
  Stream<List<Order>> watchUserOrders(String userId) => const Stream.empty();
}

class _PendingOrderService implements FirestoreOrderService {
  final Completer<Order> completer = Completer<Order>();
  int createOrderCalls = 0;

  @override
  Future<Order> createOrder({
    required String userId,
    required List<CartItem> cartItems,
    required Map<String, int> newContainerCounts,
    required String fulfillment,
    required String paymentMethod,
    String deliveryAddress = '',
    String recipientName = '',
    String recipientPhone = '',
    String deliverySlotId = '',
  }) {
    createOrderCalls++;
    return completer.future;
  }

  @override
  Stream<Order?> watchOrder(String orderId) => const Stream.empty();

  @override
  Stream<List<OrderStatusHistory>> watchStatusHistory(String orderId) =>
      const Stream.empty();

  @override
  Stream<List<Order>> watchUserOrders(String userId) => const Stream.empty();
}
