import 'dart:async';

import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/checkout/checkout_page.dart';
import 'package:aquera/features/delivery/delivery_slot_provider.dart';
import 'package:aquera/features/orders/order_provider.dart';
import 'package:aquera/features/products/product_provider.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/models/cart_item.dart';
import 'package:aquera/core/models/delivery_slot.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/core/services/auth_service.dart';
import 'package:aquera/core/services/delivery_slot_service.dart';
import 'package:aquera/core/services/firestore_order_service.dart';
import 'package:aquera/core/services/product_service.dart';
import 'package:aquera/core/services/users_service.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('checkout stays usable on a narrow phone viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final cart = CartProvider()..add('product-1');
    addTearDown(cart.dispose);

    await _pumpCheckout(tester, cart, _FakeOrderService());
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(find.text('Place order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty checkout offers a direct route back to products', (
    tester,
  ) async {
    final cart = CartProvider();
    addTearDown(cart.dispose);

    await _pumpCheckout(tester, cart, _FakeOrderService());

    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Browse products'), findsOneWidget);
  });

  testWidgets('delivery clears a selected slot when it becomes unavailable', (
    tester,
  ) async {
    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService();
    final slotDate = DateTime.now().add(const Duration(days: 1));
    final selectedSlot = DeliverySlot(
      id: DeliverySlot.idFor(slotDate),
      startsAt: slotDate,
      capacity: 1,
      bookedCount: 0,
      isOpen: true,
    );
    final otherSlotDate = slotDate.add(const Duration(hours: 1));
    final otherSlot = DeliverySlot(
      id: DeliverySlot.idFor(otherSlotDate),
      startsAt: otherSlotDate,
      capacity: 2,
      bookedCount: 0,
      isOpen: true,
    );
    final slotController = StreamController<List<DeliverySlot>>.broadcast();
    final slotService = _FakeDeliverySlotService(stream: slotController.stream);
    addTearDown(cart.dispose);
    addTearDown(slotController.close);

    await _pumpCheckout(tester, cart, orderService, slotService: slotService);
    slotController.add([selectedSlot, otherSlot]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();

    final slotField = find.byKey(const ValueKey('delivery-slot-field'));
    await tester.ensureVisible(slotField);
    await tester.tap(slotField);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(selectedSlot.timeLabel));
    await tester.pumpAndSettle();

    final closedSlot = DeliverySlot(
      id: selectedSlot.id,
      startsAt: selectedSlot.startsAt,
      capacity: 1,
      bookedCount: 1,
      isOpen: true,
    );
    slotController.add([closedSlot, otherSlot]);
    await tester.pumpAndSettle();

    final refreshedSlotField = find.byKey(
      const ValueKey('delivery-slot-field'),
    );
    expect(refreshedSlotField, findsOneWidget);
    expect(
      tester.state<FormFieldState<String>>(refreshedSlotField).value,
      isNull,
    );
    slotController.add([selectedSlot, otherSlot]);
    await tester.pumpAndSettle();
    final reopenedSlotField = find.byKey(const ValueKey('delivery-slot-field'));
    expect(reopenedSlotField, findsOneWidget);
    expect(
      tester.state<FormFieldState<String>>(reopenedSlotField).value,
      isNull,
    );
    expect(orderService.createdOrder, isNull);
  });

  testWidgets('delivery checkout selects an area and requires street details', (
    tester,
  ) async {
    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService();
    final slotDate = DateTime.now().add(const Duration(days: 1));
    final slot = DeliverySlot(
      id: DeliverySlot.idFor(slotDate),
      startsAt: slotDate,
      capacity: 5,
      bookedCount: 0,
      isOpen: true,
    );
    addTearDown(cart.dispose);

    await _pumpCheckout(
      tester,
      cart,
      orderService,
      slotService: _FakeDeliverySlotService(slots: [slot]),
    );

    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();

    expect(find.text('Bucana, Davao City'), findsOneWidget);
    expect(find.text('Davao Region, Mindanao'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('delivery-address-field')),
          )
          .controller!
          .text,
      '12 Sample Street',
    );
    expect(find.text('House number and street'), findsOneWidget);

    final slotLabel =
        '${slot.dateLabel} at ${slot.timeLabel} (${slot.availableCount} spots)';
    final slotField = find.byKey(const ValueKey('delivery-slot-field'));
    await tester.ensureVisible(slotField);
    await tester.tap(slotField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(slotLabel));
    await tester.pumpAndSettle();
    await _selectExistingContainers(tester, 1);
    await tester.enterText(
      find.byKey(const ValueKey('delivery-address-field')),
      '',
    );
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your house number and street.'), findsOneWidget);
    expect(orderService.createdOrder, isNull);
  });

  testWidgets('pickup can proceed while delivery schedules are loading', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService();
    addTearDown(cart.dispose);

    await _pumpCheckout(
      tester,
      cart,
      orderService,
      slotService: _FakeDeliverySlotService(pending: true),
    );
    expect(tester.takeException(), isNull);

    await _selectExistingContainers(tester, 1);
    expect(find.text('Cash on Pickup'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('checkout-contact-name')),
          )
          .controller!
          .text,
      'Customer',
    );
    final placeOrder = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Place order'),
    );
    expect(placeOrder.onPressed, isNotNull);

    await tester.enterText(
      find.byKey(const ValueKey('checkout-contact-name')),
      '',
    );
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(orderService.createdOrder, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('checkout-contact-name')),
      'Customer',
    );
    await tester.enterText(
      find.byKey(const ValueKey('checkout-contact-phone')),
      '',
    );
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid Philippine mobile number, such as 09XXXXXXXXX.'),
      findsOneWidget,
    );
    expect(orderService.createdOrder, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('checkout-contact-phone')),
      '09171234567',
    );
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(orderService.paymentMethod, Order.cashOnPickup);
    expect(orderService.fulfillment, 'Pickup');
    expect(orderService.recipientName, 'Customer');
    expect(orderService.recipientPhone, '09171234567');
    expect(cart.items, isEmpty);
    await tester.scrollUntilVisible(find.text('Cash is due at handover'), 200);
    expect(find.text('Cash is due at handover'), findsOneWidget);
  });

  testWidgets('delivery selects a real slot and uses cash on delivery', (
    tester,
  ) async {
    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService();
    final slotDate = DateTime.now().add(const Duration(days: 1));
    final slot = DeliverySlot(
      id: DeliverySlot.idFor(slotDate),
      startsAt: slotDate,
      capacity: 5,
      bookedCount: 1,
      isOpen: true,
    );
    addTearDown(cart.dispose);

    await _pumpCheckout(
      tester,
      cart,
      orderService,
      slotService: _FakeDeliverySlotService(slots: [slot]),
    );
    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();

    final slotLabel =
        '${slot.dateLabel} at ${slot.timeLabel} (${slot.availableCount} spots)';
    final slotField = find.byKey(const ValueKey('delivery-slot-field'));
    await tester.ensureVisible(slotField);
    await tester.tap(slotField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(slotLabel));
    await tester.pumpAndSettle();
    await _selectExistingContainers(tester, 1);
    expect(find.text('Cash on Delivery'), findsOneWidget);
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(orderService.fulfillment, 'Delivery');
    expect(orderService.paymentMethod, Order.cashOnDelivery);
    expect(orderService.deliverySlotId, slot.id);
    expect(orderService.deliveryAddress, contains('12 Sample Street'));
    expect(orderService.deliveryAddress, contains('Bucana, Davao City'));
    expect(orderService.createdOrder?.fee, 0);
    expect(orderService.createdOrder?.total, 25);
    expect(find.text('Cash is due at handover'), findsOneWidget);
    expect(cart.items, isEmpty);
  });

  testWidgets('delivery below three gallons includes the delivery fee', (
    tester,
  ) async {
    final product = const Product(
      id: 'product-1',
      name: 'Purified water',
      type: 'purified',
      size: Product.oneGallonSize,
      price: 10,
      containerPrice: 15,
    );
    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService();
    final slotDate = DateTime.now().add(const Duration(days: 1));
    final slot = DeliverySlot(
      id: DeliverySlot.idFor(slotDate),
      startsAt: slotDate,
      capacity: 5,
      bookedCount: 0,
      isOpen: true,
    );
    addTearDown(cart.dispose);

    await _pumpCheckout(
      tester,
      cart,
      orderService,
      product: product,
      slotService: _FakeDeliverySlotService(slots: [slot]),
    );
    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();
    final slotLabel =
        '${slot.dateLabel} at ${slot.timeLabel} (${slot.availableCount} spots)';
    final slotField = find.byKey(const ValueKey('delivery-slot-field'));
    await tester.ensureVisible(slotField);
    await tester.tap(slotField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(slotLabel));
    await tester.pumpAndSettle();
    await _selectExistingContainers(tester, 1);

    expect(
      find.text('Orders under 3 gallons include a PHP 10.00 delivery fee.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(orderService.createdOrder?.fee, 10);
    expect(orderService.createdOrder?.total, 20);
  });

  testWidgets('delivery at three gallons waives the delivery fee', (
    tester,
  ) async {
    final product = const Product(
      id: 'product-1',
      name: 'Purified water',
      type: 'purified',
      size: Product.oneGallonSize,
      price: 10,
      containerPrice: 15,
    );
    final cart = CartProvider()
      ..add('product-1')
      ..setQuantity('product-1', 3);
    final orderService = _FakeOrderService();
    final slotDate = DateTime.now().add(const Duration(days: 1));
    final slot = DeliverySlot(
      id: DeliverySlot.idFor(slotDate),
      startsAt: slotDate,
      capacity: 5,
      bookedCount: 0,
      isOpen: true,
    );
    addTearDown(cart.dispose);

    await _pumpCheckout(
      tester,
      cart,
      orderService,
      product: product,
      slotService: _FakeDeliverySlotService(slots: [slot]),
    );
    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();
    final slotLabel =
        '${slot.dateLabel} at ${slot.timeLabel} (${slot.availableCount} spots)';
    final slotField = find.byKey(const ValueKey('delivery-slot-field'));
    await tester.ensureVisible(slotField);
    await tester.tap(slotField);
    await tester.pumpAndSettle();
    await tester.tap(find.text(slotLabel));
    await tester.pumpAndSettle();
    await _selectExistingContainers(tester, 3);

    expect(
      find.text('Delivery is free for orders of 3 gallons or more.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(orderService.createdOrder?.fee, 0);
    expect(orderService.createdOrder?.total, 30);
  });

  testWidgets('missing containers require confirmation and are charged', (
    tester,
  ) async {
    final cart = CartProvider()
      ..add('product-1')
      ..setQuantity('product-1', 2);
    final orderService = _FakeOrderService();
    addTearDown(cart.dispose);

    await _pumpCheckout(tester, cart, orderService);
    await _selectExistingContainers(tester, 1);
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(find.text('Add matching containers?'), findsOneWidget);
    expect(find.textContaining('1 × 5-gallon jug — PHP 15.00'), findsOneWidget);
    await tester.tap(find.text('Go back and change'));
    await tester.pumpAndSettle();
    expect(orderService.newContainerCounts, isNull);
    expect(cart.items, hasLength(1));

    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to checkout'));
    await tester.pumpAndSettle();

    expect(orderService.newContainerCounts, {'product-1': 1});
    expect(orderService.createdOrder?.total, 65);
    expect(cart.items, isEmpty);
  });

  testWidgets('leaving checkout asks for confirmation first', (tester) async {
    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService();
    addTearDown(cart.dispose);

    await _pumpCheckout(tester, cart, orderService, openAsRoute: true);
    await tester.tap(find.text('Open checkout'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Go back from checkout?'), findsOneWidget);
    await tester.tap(find.text('Stay in checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    expect(cart.items, hasLength(1));
  });

  testWidgets('checkout cannot be abandoned while an order is submitting', (
    tester,
  ) async {
    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService()
      ..createOrderGate = Completer<void>();
    addTearDown(cart.dispose);

    await _pumpCheckout(tester, cart, orderService, openAsRoute: true);
    await tester.tap(find.text('Open checkout'));
    await tester.pumpAndSettle();
    await _selectExistingContainers(tester, 1);
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pump();
    expect(orderService.createOrderStarted, isTrue);

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Go back from checkout?'), findsNothing);
    expect(find.text('Checkout'), findsOneWidget);
    expect(
      find.text('Please wait while your order is being placed.'),
      findsOneWidget,
    );

    orderService.createOrderGate!.complete();
    await tester.pumpAndSettle();

    expect(cart.items, isEmpty);
    expect(find.text('Cash is due at handover'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('order failure shows feedback and preserves the cart', (
    tester,
  ) async {
    final cart = CartProvider()..add('product-1');
    final orderService = _FakeOrderService()
      ..failure = const OrderException('That delivery slot is full.');
    addTearDown(cart.dispose);

    await _pumpCheckout(tester, cart, orderService);
    await _selectExistingContainers(tester, 1);
    await tester.ensureVisible(find.text('Place order'));
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(find.text('Unable to place order'), findsOneWidget);
    expect(find.text('That delivery slot is full.'), findsOneWidget);
    expect(cart.items, hasLength(1));
    expect(find.text('Thank you!'), findsNothing);
  });
}

Future<void> _pumpCheckout(
  WidgetTester tester,
  CartProvider cart,
  _FakeOrderService orderService, {
  Product? product,
  _FakeDeliverySlotService? slotService,
  bool openAsRoute = false,
}) async {
  final checkoutProduct =
      product ??
      const Product(
        id: 'product-1',
        name: 'Purified water',
        type: 'purified',
        size: Product.fiveGallonSize,
        price: 25,
        containerPrice: 15,
      );
  orderService
    ..size = checkoutProduct.size
    ..unitPrice = checkoutProduct.price;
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
              phone: '09171234567',
              role: AppUser.customerRole,
              address: CustomerAddress(
                houseNumberStreet: '12 Sample Street',
                barangay: 'Bucana',
                city: 'Davao City',
                province: 'Davao Region',
              ),
            ),
          ),
        ),
        ChangeNotifierProvider.value(value: cart),
        ChangeNotifierProvider(
          create: (_) => ProductProvider(
            service: _FakeProductService(product: checkoutProduct),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => OrderProvider(service: orderService),
        ),
        ChangeNotifierProvider(
          create: (_) => DeliverySlotProvider(
            service: slotService ?? _FakeDeliverySlotService(),
          ),
        ),
      ],
      child: MaterialApp(
        home: openAsRoute ? const _CheckoutLaunchPage() : const CheckoutPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _selectExistingContainers(WidgetTester tester, int count) async {
  final field = find.byKey(const ValueKey('container-count-product-1'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  final label = '$count ${count == 1 ? 'container' : 'containers'}';
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

class _CheckoutLaunchPage extends StatelessWidget {
  const _CheckoutLaunchPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const CheckoutPage()),
        ),
        child: const Text('Open checkout'),
      ),
    ),
  );
}

class _FakeAuthGateway implements AuthGateway {
  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  Future<User> register(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) async =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signIn(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<User?> signInWithGoogle() async => throw UnimplementedError();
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
  final Product product;

  _FakeProductService({required this.product});

  @override
  Stream<List<Product>> watchProducts() => Stream.value([product]);

  @override
  Future<void> add(Product product) async {}

  @override
  Future<void> update(Product product) async {}

  @override
  Future<void> setAvailable(String id, bool value) async {}

  @override
  Future<void> setArchived(String id, bool archived) async {}
}

class _FakeDeliverySlotService implements DeliverySlotService {
  final List<DeliverySlot> slots;
  final bool pending;
  final Stream<List<DeliverySlot>>? stream;

  _FakeDeliverySlotService({
    this.slots = const [],
    this.pending = false,
    this.stream,
  });

  @override
  Stream<List<DeliverySlot>> watchSlots() =>
      stream ?? (pending ? const Stream.empty() : Stream.value(slots));

  @override
  Future<void> saveSlot(DeliverySlot slot) async {}
}

class _FakeOrderService implements FirestoreOrderService {
  String size = Product.fiveGallonSize;
  double unitPrice = 25;
  OrderException? failure;
  String? fulfillment;
  String? paymentMethod;
  String? deliveryAddress;
  String? recipientName;
  String? recipientPhone;
  String? deliverySlotId;
  Map<String, int>? newContainerCounts;
  Order? createdOrder;
  Completer<void>? createOrderGate;
  bool createOrderStarted = false;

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
  }) async {
    createOrderStarted = true;
    await createOrderGate?.future;
    this.fulfillment = fulfillment;
    this.paymentMethod = paymentMethod;
    this.deliveryAddress = deliveryAddress;
    this.recipientName = recipientName;
    this.recipientPhone = recipientPhone;
    this.deliverySlotId = deliverySlotId;
    this.newContainerCounts = newContainerCounts;
    if (failure != null) throw failure!;

    final items = cartItems
        .map(
          (item) => OrderItem(
            productId: item.productId,
            name: 'Purified water',
            size: size,
            unitPrice: unitPrice,
            quantity: item.quantity,
            containerQuantity: newContainerCounts[item.productId]!,
            containerUnitPrice: newContainerCounts[item.productId] == 0
                ? 0
                : 15,
          ),
        )
        .toList(growable: false);
    final subtotal = items.fold<double>(
      0,
      (total, item) => total + item.subtotal,
    );
    final volumeMilliGallons =
        (Product.waterVolumeMilliGallonsBySize[size] ?? 0) *
        cartItems.fold<int>(0, (total, item) => total + item.quantity);
    final fee =
        fulfillment == 'Delivery' &&
            volumeMilliGallons < Product.minimumDeliveryVolumeMilliGallons
        ? Order.deliveryFee
        : 0.0;
    createdOrder = Order(
      id: 'AQ-20261125-abcdefghijklmnopqrst',
      userId: userId,
      items: items,
      fulfillment: fulfillment,
      fee: fee,
      total: subtotal + fee,
      paymentMethod: paymentMethod,
      createdAt: DateTime(2026, 11, 25),
    );
    return createdOrder!;
  }

  @override
  Stream<Order?> watchOrder(String orderId) => const Stream.empty();

  @override
  Stream<List<OrderStatusHistory>> watchStatusHistory(String orderId) =>
      const Stream.empty();

  @override
  Stream<List<Order>> watchUserOrders(String userId) => const Stream.empty();
}
