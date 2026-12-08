import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:aquera/core/models/product.dart';

class ProductService {
  final FirebaseFirestore _firestore;

  ProductService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('products');

  Stream<List<Product>> watchProducts() {
    return _col
        .orderBy('name')
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> add(Product product) => _col.add(product.toMap());

  Future<void> update(Product product) =>
      _col.doc(product.id).update(product.toMap());

  Future<void> setAvailable(String id, bool value) =>
      _col.doc(id).update({'available': value});

  Future<void> setArchived(String id, bool value) =>
      _col.doc(id).update({'archived': value});
}
