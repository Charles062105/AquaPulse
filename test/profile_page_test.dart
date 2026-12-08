import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/profile/profile_page.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/services/auth_service.dart';
import 'package:aquera/core/services/users_service.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('profile remains usable at narrow width and 1.3x text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final users = _FakeUsersGateway();
    final auth = _authProvider(users);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Save profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile rejects an invalid name before saving', (tester) async {
    final users = _FakeUsersGateway();
    final auth = _authProvider(users);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Maria123');
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(
      find.text('Use letters, spaces, hyphens, or apostrophes only.'),
      findsOneWidget,
    );
    expect(users.updatedProfile, isNull);
  });

  testWidgets('profile save normalizes phone and confirms success', (
    tester,
  ) async {
    final users = _FakeUsersGateway();
    final auth = _authProvider(users);
    addTearDown(auth.dispose);

    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Maria Dela Cruz');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      '+63 917-123-4567',
    );
    await tester.enterText(find.byKey(const Key('profile-zip')), '4023');
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(users.updatedProfile?.name, 'Maria Dela Cruz');
    expect(users.updatedProfile?.phone, '09171234567');
    expect(users.updatedProfile?.address.country, 'Philippines');
    expect(users.updatedProfile?.address.zipCode, '4023');
    expect(find.text('Profile updated'), findsOneWidget);
  });
}

Widget _app(AuthProvider auth) => MultiProvider(
  providers: [
    ChangeNotifierProvider.value(value: auth),
    ChangeNotifierProvider(create: (_) => CartProvider()),
  ],
  child: const MaterialApp(home: ProfilePage()),
);

AuthProvider _authProvider(_FakeUsersGateway users) =>
    AuthProvider.withInitialProfile(
      auth: _FakeAuthGateway(),
      users: users,
      profile: const AppUser(
        uid: 'customer-1',
        name: 'Customer Example',
        email: 'customer@example.com',
        phone: '',
        role: AppUser.customerRole,
        address: CustomerAddress(country: 'Philippines', zipCode: '4023'),
      ),
    );

class _FakeAuthGateway implements AuthGateway {
  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  Future<User> register(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) async =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signIn(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<User?> signInWithGoogle() async => throw UnimplementedError();
}

class _FakeUsersGateway implements UsersGateway {
  AppUser? updatedProfile;

  @override
  Future<AppUser?> getProfile(String uid) async => null;

  @override
  Future<void> createCustomerProfile({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    CustomerAddress address = const CustomerAddress(),
    String landmark = '',
    String deliveryInstructions = '',
  }) async {}

  @override
  Future<void> updateProfile(AppUser user) async {
    updatedProfile = user;
  }
}
