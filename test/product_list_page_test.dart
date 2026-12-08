import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/cart/cart_page.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/features/products/product_detail_page.dart';
import 'package:aquera/features/products/product_list_page.dart';
import 'package:aquera/features/products/product_provider.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/core/services/product_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('product images expose accessible labels', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: AppProductImage(url: '', semanticLabel: 'Purified water'),
        ),
      );

      expect(find.bySemanticsLabel('Purified water'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('product details label cart navigation accurately', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final cart = CartProvider();
    final products = ProductProvider(service: _FakeProductService());
    addTearDown(cart.dispose);
    addTearDown(products.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: products),
        ],
        child: MaterialApp(
          home: const ProductDetailPage(
            product: Product(
              id: 'water-1',
              name: 'Purified water',
              type: 'purified',
              size: Product.fiveGallonSize,
              price: 25,
            ),
          ),
          routes: {
            AppRoutes.cart: (_) => const Scaffold(body: Text('Cart screen')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('Continue to Checkout'), findsNothing);
    await tester.scrollUntilVisible(find.text('View cart'), 200);
    await tester.pumpAndSettle();
    expect(find.text('View cart'), findsOneWidget);
    await tester.tap(find.text('View cart'));
    await tester.pumpAndSettle();
    expect(find.text('Cart screen'), findsOneWidget);
  });

  testWidgets('cart controls stay usable on a narrow phone screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final cart = CartProvider()..add('water-1');
    final products = ProductProvider(service: _FakeProductService());
    addTearDown(cart.dispose);
    addTearDown(products.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: products),
        ],
        child: MaterialApp(
          home: const CartPage(),
          routes: {
            AppRoutes.checkout: (_) =>
                const Scaffold(body: Text('Checkout screen')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    expect(cart.quantities, {'water-1': 2});
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Proceed to Checkout'));
    await tester.tap(find.text('Proceed to Checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout screen'), findsOneWidget);
  });

  testWidgets('product load errors are clear and retryable', (tester) async {
    final cart = CartProvider();
    final service = _FakeProductService()..failFirstLoad = true;
    final products = ProductProvider(service: service);
    addTearDown(cart.dispose);
    addTearDown(products.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: products),
        ],
        child: const MaterialApp(home: ProductListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load products.'), findsOneWidget);
    expect(find.textContaining('PERMISSION_DENIED'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Purified water'), findsOneWidget);
    expect(service.watchCalls, 2);
  });

  testWidgets('customer can add an active product and cannot see archived', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final cart = CartProvider();
    final products = ProductProvider(service: _FakeProductService());
    addTearDown(cart.dispose);
    addTearDown(products.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: products),
        ],
        child: const MaterialApp(home: ProductListPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('Archived example'), findsNothing);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Add to Cart').first,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add to Cart').first);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(cart.quantities, {'water-1': 1});
    expect(find.text('Purified water added to cart.'), findsOneWidget);
  });
}

class _FakeProductService implements ProductService {
  int watchCalls = 0;
  bool failFirstLoad = false;

  @override
  Stream<List<Product>> watchProducts() {
    watchCalls++;
    if (failFirstLoad && watchCalls == 1) {
      return Stream.error(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'PERMISSION_DENIED',
        ),
      );
    }
    return Stream.value(const [
      Product(
        id: 'water-1',
        name: 'Purified water',
        type: 'purified',
        size: Product.fiveGallonSize,
        price: 25,
      ),
      Product(
        id: 'water-archived',
        name: 'Archived example',
        type: 'mineral',
        size: Product.fiveGallonSize,
        price: 20,
        archived: true,
      ),
    ]);
  }

  @override
  Future<void> add(Product product) async {}

  @override
  Future<void> setAvailable(String id, bool value) async {}

  @override
  Future<void> setArchived(String id, bool archived) async {}

  @override
  Future<void> update(Product product) async {}
}
