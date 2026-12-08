import 'package:aquera/core/models/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a legacy profile that has no delivery fields', () {
    final user = AppUser.fromMap('user-1', {
      'name': 'Maria Clara',
      'email': 'maria@example.com',
      'phone': '',
      'role': 'customer',
    });

    expect(user.uid, 'user-1');
    expect(user.address.isEmpty, isTrue);
    expect(user.landmark, isEmpty);
    expect(user.createdAt, isNull);
    expect(user.isAdmin, isFalse);
  });

  test('stores customer delivery details and never a password', () {
    final user = AppUser(
      uid: 'user-2',
      name: 'Juan Dela Cruz',
      email: 'juan@example.com',
      phone: '09171234567',
      role: AppUser.customerRole,
      address: const CustomerAddress(
        houseNumberStreet: '12 Rizal Street',
        barangay: 'Poblacion',
        city: 'San Pedro',
        province: 'Laguna',
      ),
      landmark: 'Near the chapel',
      deliveryInstructions: 'Leave at the gate',
    );

    final data = user.toMap();
    expect(data['role'], 'customer');
    expect(data['phone'], '09171234567');
    expect(data.containsKey('password'), isFalse);
    expect(data.containsKey('confirmPassword'), isFalse);
    expect(data['address'], {
      'houseNumberStreet': '12 Rizal Street',
      'barangay': 'Poblacion',
      'city': 'San Pedro',
      'province': 'Laguna',
      'country': 'Philippines',
      'zipCode': '',
    });
    expect(user.deliveryAddressPreview, contains('12 Rizal Street'));
    expect(user.deliveryAddressPreview, contains('Leave at the gate'));

    final restored = AppUser.fromMap('user-2', data);
    expect(restored.address.barangay, 'Poblacion');
    expect(restored.address.country, 'Philippines');
    expect(restored.deliveryInstructions, 'Leave at the gate');
  });

  test('reads legacy addresses without country and ZIP fields', () {
    final address = CustomerAddress.fromDynamic({
      'houseNumberStreet': '12 Rizal Street',
      'barangay': 'Poblacion',
      'city': 'San Pedro',
      'province': 'Laguna',
    });

    expect(address.country, 'Philippines');
    expect(address.zipCode, isEmpty);
    expect(address.isEmpty, isFalse);
  });
}
