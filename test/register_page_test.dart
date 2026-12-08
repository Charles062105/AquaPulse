import 'dart:async';

import 'package:aquera/app/routes.dart';
import 'package:aquera/features/auth/register_page.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/services/auth_service.dart';
import 'package:aquera/core/services/philippine_location_service.dart';
import 'package:aquera/core/services/users_service.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingAuth auth;
  late _FakeUsersGateway users;
  late _FakeLocationGateway locations;

  setUp(() {
    auth = _RecordingAuth();
    users = _FakeUsersGateway();
    locations = _FakeLocationGateway();
  });

  Future<void> pumpRegister(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = AuthProvider(auth: auth, users: users);
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          routes: AppRoutes.routes,
          home: RegisterPage(locationGateway: locations),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the sectioned form with optional address fields', (
    tester,
  ) async {
    await pumpRegister(tester);

    expect(find.text('Create Your Account'), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);
    expect(find.text('Contact Information'), findsOneWidget);
    expect(find.text('Address Information (Optional)'), findsOneWidget);
    expect(find.text('Account Security'), findsOneWidget);
    expect(find.text('Philippines'), findsOneWidget);
    expect(find.byKey(const Key('register-barangay')), findsOneWidget);
    expect(find.byKey(const Key('register-city')), findsOneWidget);
    expect(find.byKey(const Key('register-province')), findsOneWidget);
    expect(find.byKey(const Key('register-zip')), findsOneWidget);
  });

  testWidgets('empty required fields stay on the form', (tester) async {
    await pumpRegister(tester);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your first name.'), findsOneWidget);
    expect(find.text('Enter your last name.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Enter a valid Philippine mobile number, such as 09XXXXXXXXX.'),
      findsOneWidget,
    );
    expect(
      find.text('Password must be at least 8 characters.'),
      findsOneWidget,
    );
    expect(find.text('Confirm your password.'), findsOneWidget);
    expect(auth.registerCalls, 0);
  });

  testWidgets('rejects invalid email, phone, and mismatched passwords', (
    tester,
  ) async {
    await pumpRegister(tester);

    await tester.enterText(
      find.byKey(const Key('register-first-name')),
      'Maria',
    );
    await tester.enterText(
      find.byKey(const Key('register-last-name')),
      'Clara',
    );
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'not-an-email',
    );
    await tester.enterText(find.byKey(const Key('register-phone')), '12345');
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'aquera123',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      'aquera124',
    );
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Enter a valid Philippine mobile number, such as 09XXXXXXXXX.'),
      findsOneWidget,
    );
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(auth.registerCalls, 0);
  });

  testWidgets('optional address can be blank when creating an account', (
    tester,
  ) async {
    await pumpRegister(tester);
    await _enterRequiredFields(tester);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create account?'), findsOneWidget);
    expect(auth.registerCalls, 0);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(auth.registerCalls, 1);
    expect(auth.lastEmail, 'maria@example.com');

    expect(users.createdProfile?.name, 'Maria Clara');
    expect(users.createdProfile?.address.isEmpty, isTrue);
    expect(users.createdProfile?.address.country, 'Philippines');
  });

  testWidgets('cancelling account confirmation does not register', (
    tester,
  ) async {
    await pumpRegister(tester);
    await _enterRequiredFields(tester);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create account?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(auth.registerCalls, 0);
    expect(find.text('Create Your Account'), findsOneWidget);
  });

  testWidgets('province and city changes clear dependent selections', (
    tester,
  ) async {
    await pumpRegister(tester);

    await _selectOption(tester, const Key('register-province'), 'Laguna');
    await _selectOption(tester, const Key('register-city'), 'San Pedro');
    await _selectOption(tester, const Key('register-barangay'), 'Poblacion');

    await _selectOption(tester, const Key('register-province'), 'Cavite');
    expect(locations.cityRequests, ['laguna', 'cavite']);
    expect(find.text('San Pedro'), findsNothing);
    expect(find.text('Poblacion'), findsNothing);

    await _selectOption(tester, const Key('register-city'), 'Imus');
    await _selectOption(tester, const Key('register-barangay'), 'Bayan Luma');
    await _selectOption(tester, const Key('register-city'), 'Bacoor');
    expect(find.text('Bayan Luma'), findsNothing);
  });

  testWidgets('selected address values are saved as address fields', (
    tester,
  ) async {
    await pumpRegister(tester);
    await _enterRequiredFields(tester);
    await tester.enterText(
      find.byKey(const Key('register-house')),
      '12 Rizal Street',
    );
    await tester.enterText(find.byKey(const Key('register-zip')), '4023');
    await _selectOption(tester, const Key('register-province'), 'Laguna');
    await _selectOption(tester, const Key('register-city'), 'San Pedro');
    await _selectOption(tester, const Key('register-barangay'), 'Poblacion');

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create account?'), findsOneWidget);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(users.createdProfile?.address, isNotNull);
    expect(users.createdProfile?.address.houseNumberStreet, '12 Rizal Street');
    expect(users.createdProfile?.address.barangay, 'Poblacion');
    expect(users.createdProfile?.address.city, 'San Pedro');
    expect(users.createdProfile?.address.province, 'Laguna');
    expect(users.createdProfile?.address.country, 'Philippines');
    expect(users.createdProfile?.address.zipCode, '4023');
    expect(users.createdProfile?.landmark, isEmpty);
    expect(users.createdProfile?.deliveryInstructions, isEmpty);
  });

  testWidgets('customers who already have an account can open login', (
    tester,
  ) async {
    await pumpRegister(tester);

    await tester.ensureVisible(find.text('Already have an account?  Sign In'));
    await tester.tap(find.text('Already have an account?  Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });
}

Future<void> _enterRequiredFields(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('register-first-name')), 'Maria');
  await tester.enterText(find.byKey(const Key('register-last-name')), 'Clara');
  await tester.enterText(
    find.byKey(const Key('register-email')),
    'maria@example.com',
  );
  await tester.enterText(
    find.byKey(const Key('register-phone')),
    '+63 917-123-4567',
  );
  await tester.enterText(
    find.byKey(const Key('register-password')),
    'aquera123',
  );
  await tester.enterText(
    find.byKey(const Key('register-confirm-password')),
    'aquera123',
  );
}

Future<void> _selectOption(
  WidgetTester tester,
  Key dropdownKey,
  String option,
) async {
  await tester.ensureVisible(find.byKey(dropdownKey));
  await tester.tap(find.byKey(dropdownKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

class _RecordingAuth implements AuthGateway {
  final _user = _FakeUser();
  int registerCalls = 0;
  String? lastEmail;

  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  Future<User> register(String email, String password) async {
    registerCalls += 1;
    lastEmail = email;
    return _user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signIn(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<User?> signInWithGoogle() async => throw UnimplementedError();
}

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'new-customer';

  @override
  String? get email => 'maria@example.com';
}

class _FakeUsersGateway implements UsersGateway {
  AppUser? createdProfile;

  @override
  Future<AppUser?> getProfile(String uid) async => createdProfile;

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
    createdProfile = AppUser(
      uid: uid,
      name: name,
      email: email,
      phone: phone,
      role: AppUser.customerRole,
      address: address,
      landmark: landmark,
      deliveryInstructions: deliveryInstructions,
    );
  }

  @override
  Future<void> updateProfile(AppUser user) async {}
}

class _FakeLocationGateway implements PhilippineLocationGateway {
  final cityRequests = <String>[];

  @override
  Future<List<PhilippineLocation>> fetchProvinces() async => const [
    PhilippineLocation(code: 'laguna', name: 'Laguna'),
    PhilippineLocation(code: 'cavite', name: 'Cavite'),
  ];

  @override
  Future<List<PhilippineLocation>> fetchCities(String provinceCode) async {
    cityRequests.add(provinceCode);
    return switch (provinceCode) {
      'laguna' => const [
        PhilippineLocation(code: 'san-pedro', name: 'San Pedro'),
        PhilippineLocation(code: 'calamba', name: 'Calamba'),
      ],
      'cavite' => const [
        PhilippineLocation(code: 'imus', name: 'Imus'),
        PhilippineLocation(code: 'bacoor', name: 'Bacoor'),
      ],
      _ => const [],
    };
  }

  @override
  Future<List<PhilippineLocation>> fetchBarangays(String cityCode) async =>
      switch (cityCode) {
        'san-pedro' => const [
          PhilippineLocation(code: 'poblacion', name: 'Poblacion'),
          PhilippineLocation(code: 'san-antonio', name: 'San Antonio'),
        ],
        'imus' => const [
          PhilippineLocation(code: 'bayan-luma', name: 'Bayan Luma'),
        ],
        'bacoor' => const [PhilippineLocation(code: 'molino', name: 'Molino')],
        _ => const [],
      };

  @override
  void close() {}
}
