import 'package:aquera/features/admin/admin_order_detail_page.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/delivery/delivery_slot_provider.dart';
import 'package:aquera/features/orders/order_provider.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/models/delivery_slot.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/core/services/admin_order_service.dart';
import 'package:aquera/core/services/auth_service.dart';
import 'package:aquera/core/services/delivery_slot_service.dart';
import 'package:aquera/core/services/firestore_order_service.dart';
import 'package:aquera/core/services/users_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('order management remains usable on a narrow phone screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final users = _FakeUsersGateway();
    final authProvider = AuthProvider.withInitialProfile(
      auth: _FakeAuthGateway(),
      users: users,
      profile: const AppUser(
        uid: 'admin-1',
        name: 'Admin',
        email: 'admin@aquera.test',
        phone: '',
        role: AppUser.adminRole,
      ),
    );
    final orderProvider = OrderProvider(
      service: _FakeOrderService(
        order: Order(
          id: 'AQ-20261207-abcdefghijklmnopqrst',
          userId: 'customer-1',
          items: const [
            OrderItem(
              productId: 'water-1',
              name: 'Purified water',
              size: Product.fiveGallonSize,
              unitPrice: 25,
              quantity: 1,
            ),
          ],
          fulfillment: 'Delivery',
          deliveryAddress:
              '12 Sample Street, Bucana, Davao City, Davao Region, Mindanao',
          recipientName: 'Customer Example',
          recipientPhone: '09171234567',
          deliverySlotId: '2026-12-08-10:00',
          fee: 0,
          total: 25,
          paymentMethod: Order.cashOnDelivery,
          orderStatus: 'Pending',
        ),
      ),
    );
    final adminProvider = AdminOrderProvider(
      service: AdminOrderService(firestore: _UnusedFirebaseFirestore()),
      usersService: users,
    );
    final slotProvider = DeliverySlotProvider(
      service: _EmptyDeliverySlotService(),
    );
    addTearDown(authProvider.dispose);
    addTearDown(orderProvider.dispose);
    addTearDown(adminProvider.dispose);
    addTearDown(slotProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: orderProvider),
          ChangeNotifierProvider.value(value: adminProvider),
          ChangeNotifierProvider.value(value: slotProvider),
        ],
        child: const MaterialApp(
          home: AdminOrderDetailPage(
            orderId: 'AQ-20261207-abcdefghijklmnopqrst',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Confirmed'), 200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Update order status'), findsOneWidget);
  });

  testWidgets('shows Order not found for a null stream value', (tester) async {
    final auth = _FakeAuthGateway();
    final users = _FakeUsersGateway();
    final authProvider = AuthProvider.withInitialProfile(
      auth: auth,
      users: users,
      profile: const AppUser(
        uid: 'admin-1',
        name: 'Admin',
        email: 'admin@aquera.test',
        phone: '',
        role: AppUser.adminRole,
      ),
    );
    final orderProvider = OrderProvider(service: _FakeOrderService());
    final adminProvider = AdminOrderProvider(
      service: AdminOrderService(firestore: _UnusedFirebaseFirestore()),
      usersService: users,
    );
    final slotProvider = DeliverySlotProvider(
      service: _EmptyDeliverySlotService(),
    );
    addTearDown(authProvider.dispose);
    addTearDown(orderProvider.dispose);
    addTearDown(adminProvider.dispose);
    addTearDown(slotProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: orderProvider),
          ChangeNotifierProvider.value(value: adminProvider),
          ChangeNotifierProvider.value(value: slotProvider),
        ],
        child: const MaterialApp(
          home: AdminOrderDetailPage(orderId: 'missing-order'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Order not found.'), findsOneWidget);
  });
}

class _FakeOrderService extends FirestoreOrderService {
  final Order? order;

  _FakeOrderService({this.order})
    : super(firestore: _UnusedFirebaseFirestore());

  @override
  Stream<Order?> watchOrder(String orderId) => Stream.value(order);
}

class _EmptyDeliverySlotService extends DeliverySlotService {
  _EmptyDeliverySlotService() : super(firestore: _UnusedFirebaseFirestore());

  @override
  Stream<List<DeliverySlot>> watchSlots() => Stream.value(const []);
}

class _FakeUsersGateway implements UsersGateway {
  @override
  Future<AppUser?> getProfile(String uid) async => null;

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    CustomerAddress address = const CustomerAddress(),
    String landmark = '',
    String deliveryInstructions = '',
  }) async {}

  @override
  Future<void> updateProfile(AppUser user) async {}
}

class _FakeAuthGateway implements AuthGateway {
  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  Future<User> register(String email, String password) =>
      throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) => throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signIn(String email, String password) =>
      throw UnimplementedError();

  @override
  Future<User?> signInWithGoogle() async => null;
}

class _UnusedFirebaseFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
