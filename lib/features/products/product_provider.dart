import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:aquera/core/models/product.dart';
import 'package:aquera/core/services/product_service.dart';

enum ProductFilter { all, fiveGallon, oneGallon, bottle500Ml, purified }

class ProductProvider extends ChangeNotifier {
  final ProductService _service;
  StreamSubscription<List<Product>>? _subscription;
  int _subscriptionVersion = 0;

  List<Product> _allProducts = const [];
  String _query = '';
  ProductFilter _filter = ProductFilter.all;
  String? _error;
  String? _loadError;
  bool _loading = true;
  bool _saving = false;
  String? _boundUserId;

  ProductProvider({ProductService? service})
    : _service = service ?? ProductService() {
    _listen();
  }

  void _listen() {
    final version = ++_subscriptionVersion;
    unawaited(_subscription?.cancel());
    _subscription = _service.watchProducts().listen(
      (products) {
        if (version != _subscriptionVersion) return;
        _allProducts = products;
        _loading = false;
        _error = null;
        _loadError = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (version != _subscriptionVersion) return;
        _loading = false;
        _loadError = error is FirebaseException
            ? error.message ?? 'Unable to load products.'
            : 'Unable to load products.';
        notifyListeners();
      },
    );
  }

  void reload() {
    _loading = true;
    _loadError = null;
    notifyListeners();
    _listen();
  }

  void bindToUser(String? userId) {
    if (_boundUserId == userId) return;
    _boundUserId = userId;
    reload();
  }

  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  String? get loadError => _loadError;
  String get query => _query;
  ProductFilter get filter => _filter;
  List<Product> get allProducts => List.unmodifiable(_allProducts);

  List<Product> get products {
    final query = _query.trim().toLowerCase();
    return _allProducts
        .where((product) {
          final matchesQuery =
              query.isEmpty ||
              product.name.toLowerCase().contains(query) ||
              product.type.toLowerCase().contains(query) ||
              product.description.toLowerCase().contains(query);
          final matchesFilter = switch (_filter) {
            ProductFilter.all => true,
            ProductFilter.fiveGallon => product.size == Product.fiveGallonSize,
            ProductFilter.oneGallon => product.size == Product.oneGallonSize,
            ProductFilter.bottle500Ml =>
              product.size == Product.bottle500MlSize,
            ProductFilter.purified => product.type.toLowerCase() == 'purified',
          };
          return product.hasValidCatalogData &&
              !product.archived &&
              matchesQuery &&
              matchesFilter;
        })
        .toList(growable: false);
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setFilter(ProductFilter value) {
    _filter = value;
    notifyListeners();
  }

  Future<bool> saveProduct(Product product) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      if (product.id.isEmpty) {
        await _service.add(product);
      } else {
        await _service.update(product);
      }
      return true;
    } on FirebaseException catch (error) {
      _error = error.message ?? 'Unable to save the product.';
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> setAvailable(String productId, bool available) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.setAvailable(productId, available);
      return true;
    } on FirebaseException catch (error) {
      _error = error.message ?? 'Unable to update product availability.';
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> setArchived(String productId, bool archived) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.setArchived(productId, archived);
      return true;
    } on FirebaseException catch (error) {
      _error = error.message ?? 'Unable to update product archive status.';
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscriptionVersion++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
