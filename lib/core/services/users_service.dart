import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:aquera/core/models/app_user.dart';

abstract interface class UsersGateway {
  Future<AppUser?> getProfile(String uid);
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    CustomerAddress address = const CustomerAddress(),
    String landmark = '',
    String deliveryInstructions = '',
  });
  Future<void> updateProfile(AppUser user);
}

class UsersService implements UsersGateway {
  final FirebaseFirestore _firestore;

  UsersService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Future<AppUser?> getProfile(String uid) async {
    final snapshot = await _userDocument(uid).get();
    final data = snapshot.data();
    return data == null ? null : AppUser.fromMap(snapshot.id, data);
  }

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    CustomerAddress address = const CustomerAddress(),
    String landmark = '',
    String deliveryInstructions = '',
  }) async {
    final document = _userDocument(uid);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(document);
      if (existing.exists) {
        throw StateError('A profile already exists for this account.');
      }
      final trimmedPhone = phone.trim();
      final trimmedLandmark = landmark.trim();
      final trimmedInstructions = deliveryInstructions.trim();
      final hasDeliveryDetails =
          trimmedPhone.isNotEmpty ||
          !address.isEmpty ||
          trimmedLandmark.isNotEmpty ||
          trimmedInstructions.isNotEmpty;
      final Map<String, dynamic> profile;
      if (hasDeliveryDetails) {
        profile = AppUser(
          uid: uid,
          name: name.trim(),
          email: email.trim(),
          phone: trimmedPhone,
          role: AppUser.customerRole,
          address: address,
          landmark: trimmedLandmark,
          deliveryInstructions: trimmedInstructions,
        ).toMap();
      } else {
        profile =
            AppUser(
                uid: uid,
                name: name.trim(),
                email: email.trim(),
                phone: '',
                role: AppUser.customerRole,
              ).toMap()
              ..remove('address')
              ..remove('landmark')
              ..remove('deliveryInstructions');
      }
      profile['createdAt'] = FieldValue.serverTimestamp();
      profile['updatedAt'] = FieldValue.serverTimestamp();
      transaction.set(document, profile);
    });
  }

  @override
  Future<void> updateProfile(AppUser user) {
    return _userDocument(user.uid).update({
      'name': user.name.trim(),
      'phone': user.phone.trim(),
      'address': user.address.toMap(),
      'landmark': user.landmark.trim(),
      'deliveryInstructions': user.deliveryInstructions.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
