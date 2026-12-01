import 'package:aquera/features/products/providers/product_provider.dart';
import 'package:aquera/models/product.dart';
import 'package:aquera/services/product_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'restarts the catalog stream when the authenticated user changes',
    () async {
      final service = _FakeProductService();
      final provider = ProductProvider(service: service);
      addTearDown(provider.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(service.watchCalls, 1);
      provider.bindToUser('customer-1');
      await Future<void>.delayed(Duration.zero);

      expect(service.watchCalls, 2);
      provider.bindToUser('customer-1');
      expect(service.watchCalls, 2);
    },
  );

  test(
    'search matches product descriptions as well as names and types',
    () async {
      final provider = ProductProvider(service: _FakeProductService());
      addTearDown(provider.dispose);
      await Future<void>.delayed(Duration.zero);

      provider.setQuery('clean drinking');

      expect(provider.products.map((product) => product.id), ['water-1']);
    },
  );

  test('customer product results omit archived products', () async {
    final provider = ProductProvider(service: _FakeProductService());
    addTearDown(provider.dispose);
    await Future<void>.delayed(Duration.zero);

    expect(
      provider.allProducts.map((product) => product.id),
      contains('water-archived'),
    );
    expect(
      provider.products.map((product) => product.id),
      isNot(contains('water-archived')),
    );
  });

  test(
    'customer product results omit mineral and unsupported legacy items',
    () async {
      final provider = ProductProvider(service: _FakeProductService());
      addTearDown(provider.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(provider.products.map((product) => product.id), ['water-1']);
    },
  );
}

class _FakeProductService implements ProductService {
  int watchCalls = 0;

  @override
  Stream<List<Product>> watchProducts() {
    watchCalls++;
    return Stream.value(const [
      Product(
        id: 'water-1',
        name: 'Purified Water Refill',
        type: 'purified',
        size: Product.fiveGallonSize,
        description: 'Clean drinking water',
        price: 25,
      ),
      Product(
        id: 'water-2',
        name: 'Legacy product',
        type: 'mineral',
        size: Product.fiveGallonSize,
        description: 'Bottled product',
        price: 35,
      ),
      Product(
        id: 'water-archived',
        name: 'Archived water',
        type: 'purified',
        size: Product.oneGallonSize,
        price: 20,
        archived: true,
      ),
    ]);
  }

  @override
  Future<void> add(Product product) async {}

  @override
  Future<void> setAvailable(String productId, bool available) async {}

  @override
  Future<void> setArchived(String productId, bool archived) async {}

  @override
  Future<void> update(Product product) async {}
}
