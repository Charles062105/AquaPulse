import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerAddress {
  final String houseNumberStreet;
  final String barangay;
  final String city;
  final String province;
  final String country;
  final String zipCode;

  const CustomerAddress({
    this.houseNumberStreet = '',
    this.barangay = '',
    this.city = '',
    this.province = '',
    this.country = 'Philippines',
    this.zipCode = '',
  });

  bool get isEmpty =>
      houseNumberStreet.trim().isEmpty &&
      barangay.trim().isEmpty &&
      city.trim().isEmpty &&
      province.trim().isEmpty &&
      zipCode.trim().isEmpty;

  factory CustomerAddress.fromDynamic(dynamic value) {
    if (value == null) return const CustomerAddress();
    if (value is! Map) {
      throw const FormatException('User profile data is malformed.');
    }
    String read(String key) {
      final field = value[key];
      if (field == null) return '';
      if (field is! String) {
        throw const FormatException('User profile data is malformed.');
      }
      return field;
    }

    return CustomerAddress(
      houseNumberStreet: read('houseNumberStreet'),
      barangay: read('barangay'),
      city: read('city'),
      province: read('province'),
      country: read('country').isEmpty ? 'Philippines' : read('country'),
      zipCode: read('zipCode'),
    );
  }

  Map<String, String> toMap() => {
    'houseNumberStreet': houseNumberStreet.trim(),
    'barangay': barangay.trim(),
    'city': city.trim(),
    'province': province.trim(),
    'country': country.trim(),
    'zipCode': zipCode.trim(),
  };
}

class AppUser {
  static const customerRole = 'customer';
  static const adminRole = 'admin';
  static const validRoles = {customerRole, adminRole};

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role;
  final CustomerAddress address;
  final String landmark;
  final String deliveryInstructions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.address = const CustomerAddress(),
    this.landmark = '',
    this.deliveryInstructions = '',
    this.createdAt,
    this.updatedAt,
  });

  bool get isAdmin => role == adminRole;

  /// Single delivery string used to prefill checkout. Checkout still requires
  /// the customer to confirm a complete address before a delivery order.
  String get deliveryAddressPreview {
    final parts = [
      address.houseNumberStreet,
      address.barangay,
      address.city,
      address.province,
      if (address.zipCode.trim().isNotEmpty) 'ZIP ${address.zipCode.trim()}',
    ].map((part) => part.trim()).where((part) => part.isNotEmpty);
    final lines = <String>[];
    final streetLine = parts.join(', ');
    if (streetLine.isNotEmpty) lines.add(streetLine);
    if (landmark.trim().isNotEmpty) {
      lines.add('Landmark: ${landmark.trim()}');
    }
    if (deliveryInstructions.trim().isNotEmpty) {
      lines.add(deliveryInstructions.trim());
    }
    return lines.join('\n');
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    final name = data['name'];
    final email = data['email'];
    final phone = data['phone'];
    final role = data['role'];
    if (name is! String ||
        email is! String ||
        phone is! String ||
        role is! String ||
        !validRoles.contains(role)) {
      throw const FormatException('User profile data is malformed.');
    }
    return AppUser(
      uid: uid,
      name: name,
      email: email,
      phone: phone,
      role: role,
      address: CustomerAddress.fromDynamic(data['address']),
      landmark: _optionalString(data['landmark']),
      deliveryInstructions: _optionalString(data['deliveryInstructions']),
      createdAt: _optionalDate(data['createdAt']),
      updatedAt: _optionalDate(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name.trim(),
    'email': email.trim(),
    'phone': phone.trim(),
    'role': role,
    'address': address.toMap(),
    'landmark': landmark.trim(),
    'deliveryInstructions': deliveryInstructions.trim(),
  };

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? role,
    CustomerAddress? address,
    String? landmark,
    String? deliveryInstructions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      address: address ?? this.address,
      landmark: landmark ?? this.landmark,
      deliveryInstructions: deliveryInstructions ?? this.deliveryInstructions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String _optionalString(dynamic value) {
    if (value == null) return '';
    if (value is! String) {
      throw const FormatException('User profile data is malformed.');
    }
    return value;
  }

  static DateTime? _optionalDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    throw const FormatException('User profile data is malformed.');
  }
}
