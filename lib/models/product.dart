class Product {
  static const String fiveGallonSize = '5-gallon';
  static const String oneGallonSize = '1-gallon';
  static const String bottle500MlSize = '500-ml';
  static const int minimumDeliveryVolumeMilliGallons = 3000;
  static const Map<String, int> waterVolumeMilliGallonsBySize = {
    fiveGallonSize: 5000,
    oneGallonSize: 1000,
    bottle500MlSize: 132,
  };
  static const Map<String, String> waterSizeLabels = {
    fiveGallonSize: '5-gallon refill',
    oneGallonSize: '1-gallon refill',
    bottle500MlSize: '500 mL bottle',
  };
  static const Map<String, String> containerLabels = {
    fiveGallonSize: '5-gallon jug',
    oneGallonSize: '1-gallon jug',
    bottle500MlSize: '500 mL bottle',
  };

  final String id;
  final String name;
  final String type;
  final String size;
  final int? waterVolumeMilliGallons;
  final String description;
  final double price;
  final double? containerPrice;
  final bool available;
  final bool archived;
  final String imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    this.size = '',
    this.waterVolumeMilliGallons,
    this.containerPrice,
    this.available = true,
    this.archived = false,
    this.description = '',
    this.imageUrl = '',
  });

  String get sizeLabel => waterSizeLabels[size] ?? size;

  String get containerLabel => containerLabels[size] ?? size;

  int? get volumeMilliGallons =>
      volumeMilliGallonsForSize(size) ?? waterVolumeMilliGallons;

  bool get hasSupportedSize =>
      size.trim().isNotEmpty && (volumeMilliGallons ?? 0) > 0;

  static int? volumeMilliGallonsForSize(String size) {
    final fixedVolume = waterVolumeMilliGallonsBySize[size];
    if (fixedVolume != null) return fixedVolume;

    final value = size.trim().toLowerCase();
    final gallons = RegExp(r'^(\d+(?:\.\d+)?)\s*-?\s*(?:gal|gallons?)$')
        .firstMatch(value);
    if (gallons != null) {
      final amount = double.tryParse(gallons.group(1)!);
      return _validVolumeMilliGallons(amount == null ? null : amount * 1000);
    }

    final milliliters = RegExp(
      r'^(\d+(?:\.\d+)?)\s*-?\s*(?:ml|millilit(?:er|re)s?)$',
    ).firstMatch(value);
    if (milliliters != null) {
      final amount = double.tryParse(milliliters.group(1)!);
      return _validVolumeMilliGallons(
        amount == null ? null : amount / 3785.411784 * 1000,
      );
    }
    return null;
  }

  static int? _validVolumeMilliGallons(double? volume) {
    if (volume == null ||
        !volume.isFinite ||
        volume <= 0 ||
        volume > 2147483647) {
      return null;
    }
    final rounded = volume.round();
    return rounded > 0 ? rounded : null;
  }

  static String normalizeSizeLabel(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  bool get hasValidCatalogData =>
      type == 'purified' && hasSupportedSize && price > 0;

  bool get isOrderable => hasValidCatalogData && available && !archived;

  factory Product.fromMap(String id, Map<String, dynamic> data) {
    final name = data['name'];
    final type = data['type'];
    final size = data['size'];
    final volumeMilliGallons = data['volumeMilliGallons'];
    final description = data['description'];
    final price = data['price'];
    final containerPrice = data['containerPrice'];
    final available = data['available'];
    final archived = data['archived'];
    final imageUrl = data['imageUrl'];
    if (name is! String ||
        type is! String ||
        price is! num ||
        !price.isFinite ||
        (size != null && size is! String) ||
        (volumeMilliGallons != null &&
            (volumeMilliGallons is! int || volumeMilliGallons <= 0)) ||
        (description != null && description is! String) ||
        (containerPrice != null &&
            (containerPrice is! num || !containerPrice.isFinite)) ||
        (imageUrl != null && imageUrl is! String) ||
        (available != null && available is! bool) ||
        (archived != null && archived is! bool)) {
      throw const FormatException('Product data is malformed.');
    }
    final isAvailable = available == null || available == true;
    return Product(
      id: id,
      name: name,
      type: type,
      size: size ?? '',
      waterVolumeMilliGallons: volumeMilliGallons as int?,
      description: description ?? '',
      price: price.toDouble(),
      containerPrice: (containerPrice as num?)?.toDouble(),
      available: isAvailable,
      archived: archived == true,
      imageUrl: imageUrl ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'type': type,
    'size': size,
    if (volumeMilliGallons != null) 'volumeMilliGallons': volumeMilliGallons,
    'description': description,
    'price': price,
    if (containerPrice != null) 'containerPrice': containerPrice,
    'available': available,
    'archived': archived,
    'imageUrl': imageUrl,
  };
}
