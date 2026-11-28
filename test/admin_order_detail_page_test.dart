import 'package:aquera/features/admin/presentation/admin_order_detail_page.dart';
import 'package:aquera/features/admin/providers/admin_order_provider.dart';
import 'package:aquera/features/authentication/providers/auth_provider.dart';
import 'package:aquera/features/delivery_slots/providers/delivery_slot_provider.dart';
import 'package:aquera/features/orders/providers/order_provider.dart';
import 'package:aquera/models/app_user.dart';
import 'package:aquera/models/delivery_slot.dart';
import 'package:aquera/models/order.dart';
import 'package:aquera/services/admin_order_service.dart';
import 'package:aquera/services/auth_service.dart';
import 'package:aquera/services/delivery_slot_service.dart';
import 'package:aquera/services/firestore_order_service.dart';
import 'package:aquera/services/users_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows Order not found for a null stream value', (
    tester,
  ) async {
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
    final orderProvider = OrderProvider(
      service: _MissingOrderService(),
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
          home: AdminOrderDetailPage(orderId: 'missing-order'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Order not found.'), findsOneWidget);
  });
}

class _MissingOrderService extends FirestoreOrderService {
  _MissingOrderService() : super(firestore: _UnusedFirebaseFirestore());

  @override
  Stream<Order?> watchOrder(String orderId) => Stream.value(null);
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
  Future<void> sendPasswordReset(String email) =>
      throw UnimplementedError();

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
