import 'package:aquera/core/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads legacy products without descriptions or images', () {
    final product = Product.fromMap('water-1', {
      'name': 'Purified water',
      'type': 'purified',
      'price': 25,
    });

    expect(product.description, isEmpty);
    expect(product.imageUrl, isEmpty);
    expect(product.available, isTrue);
    expect(product.archived, isFalse);
    expect(product.hasSupportedSize, isFalse);
    expect(product.isOrderable, isFalse);
  });

  test('round trips optional details and archive state', () {
    const product = Product(
      id: 'water-1',
      name: 'Purified water',
      type: 'purified',
      size: Product.fiveGallonSize,
      description: 'Clean drinking water',
      price: 25,
      containerPrice: 100,
      imageUrl: 'https://example.com/water.jpg',
      archived: true,
    );

    final restored = Product.fromMap(product.id, product.toMap());

    expect(restored.description, product.description);
    expect(restored.imageUrl, product.imageUrl);
    expect(restored.size, product.size);
    expect(restored.containerPrice, 100);
    expect(restored.archived, isTrue);
    expect(restored.isOrderable, isFalse);
  });

  test('only supported purified refill sizes are orderable', () {
    const product = Product(
      id: 'water-1',
      name: 'Purified Water Refill',
      type: 'purified',
      size: Product.oneGallonSize,
      price: 15,
    );
    const mineral = Product(
      id: 'water-2',
      name: 'Mineral Water',
      type: 'mineral',
      size: Product.oneGallonSize,
      price: 15,
    );

    expect(product.isOrderable, isTrue);
    expect(mineral.isOrderable, isFalse);
  });

  test('converts supported refill sizes to delivery volume', () {
    const fiveGallon = Product(
      id: 'five-gallon',
      name: 'Purified water',
      type: 'purified',
      size: Product.fiveGallonSize,
      price: 25,
    );
    const oneGallon = Product(
      id: 'one-gallon',
      name: 'Purified water',
      type: 'purified',
      size: Product.oneGallonSize,
      price: 10,
    );
    const bottle = Product(
      id: '500-ml',
      name: 'Purified water',
      type: 'purified',
      size: Product.bottle500MlSize,
      price: 1,
    );

    expect(fiveGallon.volumeMilliGallons, 5000);
    expect(oneGallon.volumeMilliGallons, 1000);
    expect(bottle.volumeMilliGallons, 132);
  });

  test('custom size labels derive volume for ordering and delivery fees', () {
    final product = Product.fromMap('legacy-custom-size', {
      'name': 'Purified water',
      'type': 'purified',
      'size': '3 gallon',
      'volumeMilliGallons': 3000,
      'price': 20,
    });

    expect(product.sizeLabel, '3 gallon');
    expect(product.volumeMilliGallons, 3000);
    expect(product.hasSupportedSize, isTrue);
    expect(product.isOrderable, isTrue);
    expect(Product.volumeMilliGallonsForSize('750 mL'), 198);
    expect(Product.volumeMilliGallonsForSize('3 gal'), 3000);
    expect(Product.volumeMilliGallonsForSize('large bottle'), isNull);
  });

  test(
    'supported size mapping takes precedence over legacy volume metadata',
    () {
      final product = Product.fromMap('legacy-five-gallon', {
        'name': 'Purified water',
        'type': 'purified',
        'size': Product.fiveGallonSize,
        'volumeMilliGallons': 3000,
        'price': 20,
      });

      expect(product.volumeMilliGallons, 5000);
      expect(product.isOrderable, isTrue);
    },
  );
}
