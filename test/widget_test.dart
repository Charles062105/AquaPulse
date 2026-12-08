import 'package:aquera/app/app.dart';
import 'package:aquera/app/auth_gate.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';
import 'package:aquera/features/admin/admin_dashboard_page.dart';
import 'package:aquera/features/admin/admin_orders_page.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/products/product_provider.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/models/cash_payment_audit.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/core/services/admin_order_service.dart';
import 'package:aquera/core/services/auth_service.dart';
import 'package:aquera/core/services/product_service.dart';
import 'package:aquera/core/services/users_service.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('admin order filters reuse the existing orders stream', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final service = _FakeAdminOrderService();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AdminOrderProvider(
          service: service,
          usersService: _FakeUsersGateway(),
        ),
        child: const MaterialApp(home: AdminOrdersPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(service.watchOrdersCalls, 1);

    await tester.enterText(find.byType(TextField), 'AQ-123');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(service.watchOrdersCalls, 1);

    await tester.tap(find.byKey(const ValueKey('admin-order-status-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delivered').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(service.watchOrdersCalls, 1);
  });

  testWidgets('profile recovery does not report failure before an attempt', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            AuthProvider(auth: _FakeAuthGateway(), users: _FakeUsersGateway()),
        child: const MaterialApp(home: ProfileRecoveryPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Your account profile is missing. Create a customer profile to continue.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Your account profile could not be created. Check your connection and try again.',
      ),
      findsNothing,
    );
  });

  testWidgets('signed-out app starts on login and registration is routable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            AuthProvider(auth: _FakeAuthGateway(), users: _FakeUsersGateway()),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('login failures show a clear dialog', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            AuthProvider(auth: _FakeAuthGateway(), users: _FakeUsersGateway()),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Unable to sign in'), findsOneWidget);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  testWidgets('Google sign-in failures show configuration guidance', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            AuthProvider(auth: _FakeAuthGateway(), users: _FakeUsersGateway()),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.text('Google sign-in unavailable'), findsOneWidget);
    expect(
      find.text(
        'Google sign-in could not be completed. Check that Google is enabled for this Firebase app, then try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('password reset success uses a privacy-aware dialog', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            AuthProvider(auth: _FakeAuthGateway(), users: _FakeUsersGateway()),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Check your inbox'), findsOneWidget);
    expect(
      find.text(
        'If an account exists for this email, a password reset link has been sent.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('signed-out users cannot open admin routes', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            AuthProvider(auth: _FakeAuthGateway(), users: _FakeUsersGateway()),
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed(AppRoutes.admin);
    await tester.pumpAndSettle();

    expect(find.text('Admin dashboard'), findsNothing);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('customer profiles cannot open admin routes', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider.withInitialProfile(
              auth: _FakeAuthGateway(),
              users: _FakeUsersGateway(),
              profile: const AppUser(
                uid: 'customer-1',
                name: 'Customer',
                email: 'customer@example.com',
                phone: '',
                role: AppUser.customerRole,
              ),
            ),
          ),
          ChangeNotifierProvider(create: (_) => CartProvider()),
          ChangeNotifierProvider(
            create: (_) => ProductProvider(service: _FakeProductService()),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed(AppRoutes.admin);
    await tester.pumpAndSettle();

    expect(find.text('Access denied'), findsOneWidget);
    expect(find.text('Admin dashboard'), findsNothing);

    navigator.pushNamed(AppRoutes.adminTransactions);
    await tester.pumpAndSettle();

    expect(find.text('Access denied'), findsOneWidget);
    expect(find.text('Transaction records'), findsNothing);
  });

  testWidgets('admins can open transaction records from the dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider.withInitialProfile(
              auth: _FakeAuthGateway(),
              users: _FakeUsersGateway(),
              profile: const AppUser(
                uid: 'admin-1',
                name: 'Admin',
                email: 'admin@example.com',
                phone: '',
                role: AppUser.adminRole,
              ),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => AdminOrderProvider(
              service: _FakeAdminOrderService(),
              usersService: _FakeUsersGateway(),
            ),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AQUÉRA Admin'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Transaction records'), 300);
    await tester.tap(find.text('Transaction records'));
    await tester.pumpAndSettle();

    expect(find.text('No transaction records yet.'), findsOneWidget);
  });

  testWidgets('admin dashboard shows order and payment statistics', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final service = _FakeAdminOrderService(
      orders: const [
        Order(
          id: 'pickup-paid',
          userId: 'customer-1',
          items: [],
          fulfillment: 'Pickup',
          fee: 0,
          total: 25,
          paymentMethod: Order.cashOnPickup,
          orderStatus: 'Delivered',
          paymentStatus: 'Paid',
          paidAmount: 25,
        ),
        Order(
          id: 'delivery-unpaid',
          userId: 'customer-2',
          items: [],
          fulfillment: 'Delivery',
          recipientName: 'Delivery customer',
          fee: 10,
          total: 35,
          paymentMethod: Order.cashOnDelivery,
        ),
        Order(
          id: 'pickup-unpaid',
          userId: 'customer-3',
          items: [],
          fulfillment: 'Pickup',
          recipientName: 'Pickup customer',
          fee: 0,
          total: 20,
          paymentMethod: Order.cashOnPickup,
        ),
      ],
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider.withInitialProfile(
              auth: _FakeAuthGateway(),
              users: _FakeUsersGateway(),
              profile: const AppUser(
                uid: 'admin-1',
                name: 'Admin',
                email: 'admin@example.com',
                phone: '',
                role: AppUser.adminRole,
              ),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => AdminOrderProvider(
              service: service,
              usersService: _FakeUsersGateway(),
            ),
          ),
        ],
        child: const MaterialApp(home: AdminDashboardPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    Future<void> expectMetric(String label, String value) async {
      await tester.scrollUntilVisible(find.text(label), 250);
      final card = find.ancestor(
        of: find.text(label),
        matching: find.byType(Card),
      );
      expect(
        find.descendant(of: card, matching: find.text(value)),
        findsOneWidget,
      );
      expect(tester.widget<Card>(card.first).color, isNotNull);
    }

    await expectMetric('Pickup orders', '2');
    await expectMetric('Delivery orders', '1');
    await expectMetric('Paid orders', '1');
    await expectMetric('Unpaid orders', '2');

    await tester.scrollUntilVisible(find.text('Delivery customer'), 250);
    final recentOrderCard = find
        .ancestor(
          of: find.text('Delivery customer'),
          matching: find.byType(Card),
        )
        .first;
    expect(
      find.descendant(of: recentOrderCard, matching: find.text('Delivery')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: recentOrderCard, matching: find.text('Pending')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: recentOrderCard, matching: find.text('Unpaid')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('home follows the customer design and profile can sign out', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final authGateway = _FakeAuthGateway();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider.withInitialProfile(
              auth: authGateway,
              users: _FakeUsersGateway(),
              profile: const AppUser(
                uid: 'customer-1',
                name: 'Customer',
                email: 'customer@example.com',
                phone: '',
                role: AppUser.customerRole,
              ),
            ),
          ),
          ChangeNotifierProvider(create: (_) => CartProvider()),
          ChangeNotifierProvider(
            create: (_) => ProductProvider(service: _FakeProductService()),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('Clean Water.\nDelivered to You!'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Featured products'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Featured products'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(authGateway.signOutCalls, 0);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(authGateway.signOutCalls, 1);

    authGateway.failSignOut = true;
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(find.text('Could not sign out'), findsOneWidget);
    expect(
      find.text('Network problem. Check your connection and try again.'),
      findsOneWidget,
    );
  });
}

class _FakeAuthGateway implements AuthGateway {
  int signOutCalls = 0;
  bool failSignOut = false;

  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => Stream<User?>.value(null);

  @override
  Future<User> register(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) async => Future<void>.value();

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    if (failSignOut) {
      throw FirebaseAuthException(code: 'network-request-failed');
    }
  }

  @override
  Future<User> signIn(String email, String password) async =>
      throw FirebaseAuthException(code: 'wrong-password');

  @override
  Future<User?> signInWithGoogle() async =>
      throw FirebaseAuthException(code: 'google-sign-in-failed');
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

class _FakeProductService implements ProductService {
  @override
  Stream<List<Product>> watchProducts() => Stream.value([
    const Product(
      id: 'water-1',
      name: 'Purified water',
      type: 'purified',
      size: Product.fiveGallonSize,
      price: 25,
    ),
  ]);

  @override
  Future<void> add(Product product) async {}

  @override
  Future<void> update(Product product) async {}

  @override
  Future<void> setAvailable(String id, bool value) async {}

  @override
  Future<void> setArchived(String id, bool archived) async {}
}

class _FakeAdminOrderService implements AdminOrderService {
  final List<Order> orders;
  int watchOrdersCalls = 0;

  _FakeAdminOrderService({this.orders = const []});

  @override
  Stream<List<Order>> watchOrders() {
    watchOrdersCalls += 1;
    return Stream.value(orders);
  }

  @override
  Future<CashPaymentAudit?> getCashPaymentAudit(String actionId) async => null;

  @override
  Future<void> transitionStatus({
    required String orderId,
    required OrderStatus nextStatus,
    required String adminUid,
  }) async {}

  @override
  Future<void> markCashPaymentPaid({
    required String orderId,
    required String adminUid,
  }) async {}
}
