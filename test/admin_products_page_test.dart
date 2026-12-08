import 'package:aquera/features/admin/admin_products_page.dart';
import 'package:aquera/features/products/product_provider.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/core/services/product_service.dart';
import 'package:aquera/core/services/product_image_uploader.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('catalog shows both prices on a narrow phone screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final provider = ProductProvider(
      service: _FakeProductService(
        products: const [
          Product(
            id: 'water-1',
            name: 'Purified water',
            type: 'purified',
            size: Product.oneGallonSize,
            price: 10,
            containerPrice: 15,
          ),
        ],
      ),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();

    expect(find.text('Refill PHP 10.00'), findsOneWidget);
    expect(find.text('Container PHP 15.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin can upload a product image to Cloudinary', (tester) async {
    final service = _FakeProductService();
    final uploader = _FakeProductImageUploader(
      url: 'https://res.cloudinary.com/sbh0cavx/image/upload/product.jpg',
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider, imageUploader: uploader));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('product-name-field')),
      'Purified refill',
    );
    await tester.enterText(
      find.byKey(const Key('product-size-field')),
      Product.fiveGallonSize,
    );
    await tester.enterText(
      find.byKey(const Key('product-price-field')),
      '42.50',
    );
    await tester.ensureVisible(find.byKey(const Key('product-image-picker')));
    await tester.tap(find.byKey(const Key('product-image-picker')));
    await tester.pumpAndSettle();
    expect(find.text('Allow photo selection?'), findsOneWidget);
    await tester.tap(find.text('Allow and choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(uploader.calls, 1);
    expect(
      service.addedProduct?.imageUrl,
      'https://res.cloudinary.com/sbh0cavx/image/upload/product.jpg',
    );
  });

  testWidgets('Cloudinary upload failures stay visible in the editor', (
    tester,
  ) async {
    final service = _FakeProductService();
    final uploader = _FakeProductImageUploader(
      failure: const ProductImageUploadException(
        'Unsigned upload preset was rejected.',
      ),
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider, imageUploader: uploader));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('product-image-picker')));
    await tester.tap(find.byKey(const Key('product-image-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow and choose'));
    await tester.pumpAndSettle();

    expect(find.text('Unsigned upload preset was rejected.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(service.addedProduct, isNull);
  });

  testWidgets('admin can add a validated catalog product', (tester) async {
    final service = _FakeProductService();
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('product-name-field')),
      'Purified refill',
    );
    await tester.enterText(
      find.byKey(const Key('product-size-field')),
      '3 gallons',
    );
    await tester.enterText(
      find.byKey(const Key('product-price-field')),
      '42.50',
    );
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(service.addedProduct, isNotNull);
    expect(service.addedProduct!.name, 'Purified refill');
    expect(service.addedProduct!.type, 'purified');
    expect(service.addedProduct!.size, '3 gallons');
    expect(service.addedProduct!.volumeMilliGallons, 3000);
    expect(service.addedProduct!.price, 42.5);
    expect(find.text('Product added'), findsOneWidget);
  });

  testWidgets('admin cannot add a water size that already exists', (
    tester,
  ) async {
    final service = _FakeProductService(
      products: const [
        Product(
          id: 'water-1',
          name: 'Purified water',
          type: 'purified',
          size: Product.fiveGallonSize,
          price: 25,
        ),
      ],
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('product-size-field')),
      '5 gallon',
    );
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(find.text('Water size has been created.'), findsOneWidget);
    expect(service.addedProduct, isNull);
  });

  testWidgets('declining photo selection does not start an upload', (
    tester,
  ) async {
    final uploader = _FakeProductImageUploader(
      url: 'https://example.com/a.jpg',
    );
    final provider = ProductProvider(service: _FakeProductService());
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider, imageUploader: uploader));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('product-image-picker')));
    await tester.tap(find.byKey(const Key('product-image-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(uploader.calls, 0);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('admin can update an existing product price', (tester) async {
    final service = _FakeProductService(
      products: const [
        Product(
          id: 'water-1',
          name: 'Purified refill',
          type: 'purified',
          size: Product.fiveGallonSize,
          price: 25,
        ),
      ],
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Product actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('product-price-field')),
      '32.50',
    );
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(service.updatedProduct?.id, 'water-1');
    expect(service.updatedProduct?.price, 32.5);
    expect(find.text('Product updated'), findsOneWidget);
  });

  testWidgets('editing a legacy size preserves its stored volume', (
    tester,
  ) async {
    final service = _FakeProductService(
      products: const [
        Product(
          id: 'legacy-water',
          name: 'Legacy refill',
          type: 'purified',
          size: 'legacy jug',
          waterVolumeMilliGallons: 3000,
          price: 25,
        ),
      ],
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Product actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('product-price-field')),
      '32.50',
    );
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(service.updatedProduct?.size, 'legacy jug');
    expect(service.updatedProduct?.volumeMilliGallons, 3000);
  });

  testWidgets('admin can configure the matching container price', (
    tester,
  ) async {
    final service = _FakeProductService(
      products: const [
        Product(
          id: 'water-1',
          name: 'Purified refill',
          type: 'purified',
          size: Product.fiveGallonSize,
          price: 25,
        ),
      ],
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Product actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('product-container-price-field')),
      '150',
    );
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(service.updatedProduct?.containerPrice, 150);
  });

  testWidgets('invalid product form stays open and explains the issue', (
    tester,
  ) async {
    final service = _FakeProductService();
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a product name.'), findsOneWidget);
    expect(find.text('Enter a water size.'), findsOneWidget);
    expect(service.addedProduct, isNull);
  });

  testWidgets('form uses a typed size field and requested field order', (
    tester,
  ) async {
    final provider = ProductProvider(service: _FakeProductService());
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();

    final fieldKeys = [
      const Key('product-image-control'),
      const Key('product-name-field'),
      const Key('product-size-field'),
      const Key('product-price-field'),
      const Key('product-container-price-field'),
      const Key('product-description-field'),
      const Key('product-availability-switch'),
    ];
    final fieldTops = fieldKeys
        .map((key) => tester.getTopLeft(find.byKey(key)).dy)
        .toList();
    for (var index = 1; index < fieldTops.length; index++) {
      expect(fieldTops[index], greaterThan(fieldTops[index - 1]));
    }

    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.byType(TextFormField), findsNWidgets(5));
    expect(find.text('Water volume (mL)'), findsNothing);
    expect(find.text('Image URL (optional)'), findsNothing);
  });

  testWidgets('zero prices require disabled availability and remain valid', (
    tester,
  ) async {
    final service = _FakeProductService();
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('product-name-field')),
      'Purified sample',
    );
    await tester.enterText(
      find.byKey(const Key('product-size-field')),
      Product.bottle500MlSize,
    );
    await tester.enterText(find.byKey(const Key('product-price-field')), '0');
    await tester.enterText(
      find.byKey(const Key('product-container-price-field')),
      '0',
    );
    await tester.ensureVisible(
      find.byKey(const Key('product-availability-switch')),
    );
    await tester.tap(find.byKey(const Key('product-availability-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(service.addedProduct, isNotNull);
    expect(service.addedProduct!.price, 0);
    expect(service.addedProduct!.containerPrice, isNull);
    expect(service.addedProduct!.available, isFalse);
  });

  testWidgets('product save failures remain visible in the editor', (
    tester,
  ) async {
    final service = _FakeProductService()..failAdd = true;
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('product-name-field')),
      'Purified refill',
    );
    await tester.enterText(
      find.byKey(const Key('product-size-field')),
      Product.fiveGallonSize,
    );
    await tester.enterText(find.byKey(const Key('product-price-field')), '30');
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle();

    expect(find.text('Only administrators can add products.'), findsOneWidget);
    expect(find.text('Product added'), findsNothing);
  });

  testWidgets('admin confirms archiving without deleting the product', (
    tester,
  ) async {
    final service = _FakeProductService(
      products: const [
        Product(
          id: 'water-1',
          name: 'Purified water',
          type: 'purified',
          size: Product.fiveGallonSize,
          price: 25,
        ),
      ],
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Product actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    expect(find.text('Archive Purified water?'), findsOneWidget);
    await tester.tap(find.text('Archive product'));
    await tester.pumpAndSettle();

    expect(service.archiveChanges, [('water-1', true)]);
    expect(find.text('Product archived'), findsOneWidget);
  });

  testWidgets('admin can restore an archived product', (tester) async {
    final service = _FakeProductService(
      products: const [
        Product(
          id: 'water-1',
          name: 'Purified water',
          type: 'purified',
          size: Product.fiveGallonSize,
          price: 25,
          archived: true,
        ),
      ],
    );
    final provider = ProductProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Product actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore product'));
    await tester.pumpAndSettle();

    expect(service.archiveChanges, [('water-1', false)]);
    expect(find.text('Product restored'), findsOneWidget);
  });
}

Widget _app(ProductProvider provider, {ProductImageUploader? imageUploader}) =>
    ChangeNotifierProvider.value(
      value: provider,
      child: MaterialApp(home: AdminProductsPage(imageUploader: imageUploader)),
    );

class _FakeProductImageUploader implements ProductImageUploader {
  final String? url;
  final Exception? failure;
  int calls = 0;

  _FakeProductImageUploader({this.url, this.failure});

  @override
  Future<String?> pickAndUpload() async {
    calls++;
    if (failure != null) throw failure!;
    return url;
  }
}

class _FakeProductService implements ProductService {
  final List<Product> products;
  Product? addedProduct;
  Product? updatedProduct;
  bool failAdd = false;
  final List<(String, bool)> archiveChanges = [];

  _FakeProductService({this.products = const []});

  @override
  Stream<List<Product>> watchProducts() => Stream.value(products);

  @override
  Future<void> add(Product product) async {
    if (failAdd) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Only administrators can add products.',
      );
    }
    addedProduct = product;
  }

  @override
  Future<void> setAvailable(String productId, bool available) async {}

  @override
  Future<void> setArchived(String productId, bool archived) async {
    archiveChanges.add((productId, archived));
  }

  @override
  Future<void> update(Product product) async {
    updatedProduct = product;
  }
}
