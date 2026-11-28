import 'package:aquera/features/cart/providers/cart_provider.dart';
import 'package:aquera/features/products/presentation/product_list_page.dart';
import 'package:aquera/features/products/providers/product_provider.dart';
import 'package:aquera/models/product.dart';
import 'package:aquera/services/product_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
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

    expect(find.text('Archived example'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Add to Cart').first);
    await tester.pump();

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
