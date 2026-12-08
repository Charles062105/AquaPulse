import 'package:aquera/features/admin/admin_orders_page.dart';
import 'package:aquera/features/admin/admin_transactions_page.dart';
import 'package:aquera/features/admin/admin_order_badge.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/models/cash_payment_audit.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/services/admin_order_service.dart';
import 'package:aquera/core/services/users_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('admin orders show colored fulfillment and status badges', (
    tester,
  ) async {
    final provider = AdminOrderProvider(
      service: _FakeAdminOrderService([
        _order(
          id: 'pickup-ready',
          status: 'Ready for Pickup',
          paymentStatus: 'Unpaid',
          total: 25,
          fulfillment: 'Pickup',
        ),
      ]),
      usersService: _FakeUsersGateway(),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AdminOrdersPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Pickup'), findsOneWidget);
    expect(find.text('Ready for Pickup'), findsOneWidget);
  });

  testWidgets(
    'transaction records filter payments and count only delivered paid sales',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final provider = AdminOrderProvider(
        service: _FakeAdminOrderService([
          _order(
            id: 'delivered-paid',
            status: 'Delivered',
            paymentStatus: 'Paid',
            total: 100,
            paidAmount: 100,
            lastPaymentActionId: 'payment-action-1',
          ),
          _order(
            id: 'in-transit-paid',
            status: 'On Delivery',
            paymentStatus: 'Paid',
            total: 70,
            paidAmount: 70,
          ),
          _order(
            id: 'delivered-unpaid',
            status: 'Delivered',
            paymentStatus: 'Unpaid',
            total: 30,
          ),
        ]),
        usersService: _FakeUsersGateway(),
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: AdminTransactionsPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Recognized sales'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('recognized-sales-metric')),
          matching: find.text('PHP 100.00'),
        ),
        findsOneWidget,
      );
      expect(find.text('delivered-paid'), findsOneWidget);
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('Delivered'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AdminOrderBadge),
          matching: find.text('Paid'),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('in-transit-paid'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('in-transit-paid'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('transaction-payment-filter')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unpaid').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('delivered-unpaid'), findsOneWidget);
      expect(find.text('delivered-paid'), findsNothing);
      expect(find.text('in-transit-paid'), findsNothing);
    },
  );

  testWidgets('paid transaction shows its cash-payment audit record', (
    tester,
  ) async {
    final provider = AdminOrderProvider(
      service: _FakeAdminOrderService([
        _order(
          id: 'delivered-paid',
          status: 'Delivered',
          paymentStatus: 'Paid',
          total: 100,
          paidAmount: 100,
          lastPaymentActionId: 'payment-action-1',
        ),
      ]),
      usersService: _FakeUsersGateway(),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AdminTransactionsPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('payment-audit-toggle-delivered-paid')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Amount received: PHP 100.00'), findsOneWidget);
    expect(find.text('Confirmed by admin: trusted-admin'), findsOneWidget);
    expect(find.textContaining('Recorded:'), findsOneWidget);
  });
}

Order _order({
  required String id,
  required String status,
  required String paymentStatus,
  required double total,
  double paidAmount = 0,
  String lastPaymentActionId = '',
  String fulfillment = 'Delivery',
}) => Order(
  id: id,
  userId: 'customer-1',
  items: const [],
  fulfillment: fulfillment,
  fee: 0,
  total: total,
  paymentMethod: Order.cashOnDelivery,
  orderStatus: status,
  paymentStatus: paymentStatus,
  paidAmount: paidAmount,
  lastPaymentActionId: lastPaymentActionId,
  createdAt: DateTime(2026, 11, 25),
);

class _FakeAdminOrderService implements AdminOrderService {
  final List<Order> orders;

  _FakeAdminOrderService(this.orders);

  @override
  Stream<List<Order>> watchOrders() => Stream.value(orders);

  @override
  Future<CashPaymentAudit?> getCashPaymentAudit(String actionId) async =>
      actionId == 'payment-action-1'
      ? CashPaymentAudit(
          orderId: 'delivered-paid',
          adminUid: 'trusted-admin',
          amount: 100,
          createdAt: DateTime(2026, 11, 25, 10),
        )
      : null;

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
