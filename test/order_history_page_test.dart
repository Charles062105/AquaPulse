import 'package:aquera/app/routes.dart';
import 'package:aquera/features/authentication/providers/auth_provider.dart';
import 'package:aquera/features/cart/providers/cart_provider.dart';
import 'package:aquera/features/orders/presentation/order_detail_page.dart';
import 'package:aquera/features/orders/presentation/order_history_page.dart';
import 'package:aquera/features/orders/providers/order_provider.dart';
import 'package:aquera/models/order.dart';
import 'package:aquera/services/firestore_order_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('customer can open own order and see live status history', (
    tester,
  ) async {
    final order = _customerOrder();
    final service = _FakeOrderService(order);
    final orders = OrderProvider(service: service);
    final auth = _SignedInAuthProvider();
    addTearDown(orders.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider.value(value: orders),
          ChangeNotifierProvider(create: (_) => CartProvider()),
        ],
        child: MaterialApp(
          home: const OrderHistoryPage(),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.orderDetail) {
              return MaterialPageRoute<void>(
                builder: (_) =>
                    OrderDetailPage(orderId: settings.arguments! as String),
              );
            }
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(service.requestedUserId, 'customer-1');
    expect(find.text(order.id), findsOneWidget);
    expect(find.text('Confirmed'), findsWidgets);
    await tester.tap(find.text('View details'));
    await tester.pumpAndSettle();

    expect(find.text('Order status'), findsOneWidget);
    expect(find.text('Preparing'), findsOneWidget);
    expect(find.text('11/30'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.text('12 Sample Street, Bucana, Davao City'), findsOneWidget);
    expect(service.requestedOrderId, order.id);
    expect(service.requestedHistoryOrderId, order.id);
  });
}

Order _customerOrder() => Order(
  id: 'AQ-20261130-abcdefghijklmnopqrst',
  userId: 'customer-1',
  items: const [
    OrderItem(
      productId: 'water-1',
      name: 'Purified water',
      size: '5-gallon',
      unitPrice: 25,
      quantity: 1,
    ),
  ],
  fulfillment: 'Delivery',
  deliveryAddress: '12 Sample Street, Bucana, Davao City',
  recipientName: 'Customer Example',
  recipientPhone: '09171234567',
  deliverySlotId: '2026-12-01-10:00',
  fee: 0,
  total: 25,
  paymentMethod: Order.cashOnDelivery,
  orderStatus: 'Confirmed',
  createdAt: DateTime(2026, 11, 30, 9),
);

class _FakeOrderService extends FirestoreOrderService {
  final Order order;
  String? requestedUserId;
  String? requestedOrderId;
  String? requestedHistoryOrderId;

  _FakeOrderService(this.order) : super(firestore: _UnusedFirebaseFirestore());

  @override
  Stream<List<Order>> watchUserOrders(String userId) {
    requestedUserId = userId;
    return Stream.value([order]);
  }

  @override
  Stream<Order?> watchOrder(String orderId) {
    requestedOrderId = orderId;
    return Stream.value(order);
  }

  @override
  Stream<List<OrderStatusHistory>> watchStatusHistory(String orderId) {
    requestedHistoryOrderId = orderId;
    return Stream.value([
      OrderStatusHistory(
        id: 'status-1',
        fromStatus: 'Pending',
        toStatus: 'Confirmed',
        changedBy: 'admin-1',
        changedAt: DateTime(2026, 11, 30),
      ),
    ]);
  }
}

class _SignedInAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  User? get user => _FakeUser();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUser implements User {
  @override
  String get uid => 'customer-1';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedFirebaseFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
