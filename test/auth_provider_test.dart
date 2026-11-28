import 'package:aquera/features/authentication/providers/auth_provider.dart';
import 'package:aquera/models/app_user.dart';
import 'package:aquera/services/auth_service.dart';
import 'package:aquera/services/users_service.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registration explains an existing email address', () async {
    final provider = AuthProvider(
      auth: _ThrowingAuth(FirebaseAuthException(code: 'email-already-in-use')),
      users: _FakeUsersGateway(),
    );
    addTearDown(provider.dispose);

    final ok = await provider.register(
      name: 'Maria Clara',
      email: 'maria@example.com',
      password: 'aquera123',
      contactNumber: '09171234567',
    );

    expect(ok, isFalse);
    expect(provider.error, contains('already exists'));
  });

  test('registration explains a weak password and a network problem', () async {
    final weak = AuthProvider(
      auth: _ThrowingAuth(FirebaseAuthException(code: 'weak-password')),
      users: _FakeUsersGateway(),
    );
    addTearDown(weak.dispose);
    await weak.register(
      name: 'Maria Clara',
      email: 'maria@example.com',
      password: 'aquera123',
      contactNumber: '09171234567',
    );
    expect(weak.error, contains('too weak'));

    final offline = AuthProvider(
      auth: _ThrowingAuth(
        FirebaseAuthException(code: 'network-request-failed'),
      ),
      users: _FakeUsersGateway(),
    );
    addTearDown(offline.dispose);
    await offline.register(
      name: 'Maria Clara',
      email: 'maria@example.com',
      password: 'aquera123',
      contactNumber: '09171234567',
    );
    expect(offline.error, contains('Network problem'));
  });

  test(
    'registration rejects an invalid contact number before Firebase',
    () async {
      final auth = _ThrowingAuth(
        FirebaseAuthException(code: 'email-already-in-use'),
      );
      final provider = AuthProvider(auth: auth, users: _FakeUsersGateway());
      addTearDown(provider.dispose);

      final ok = await provider.register(
        name: 'Maria Clara',
        email: 'maria@example.com',
        password: 'aquera123',
        contactNumber: '12345',
      );

      expect(ok, isFalse);
      expect(auth.registerCalls, 0);
      expect(provider.error, contains('Philippine mobile'));
    },
  );

  test('Google sign-in creates a customer profile for a new account', () async {
    final users = _FakeUsersGateway();
    final provider = AuthProvider(
      auth: _GoogleAuthGateway(
        _FakeFirebaseUser(
          uid: 'google-customer',
          email: 'google@example.com',
          displayName: 'Google Customer',
        ),
      ),
      users: users,
    );
    addTearDown(provider.dispose);

    final success = await provider.signInWithGoogle();

    expect(success, isTrue);
    expect(provider.profileState, AuthProfileState.ready);
    expect(users.createdProfile?.uid, 'google-customer');
    expect(users.createdProfile?.name, 'Google Customer');
    expect(users.createdProfile?.email, 'google@example.com');
    expect(users.createdProfile?.phone, '');
    expect(users.createdProfile?.role, AppUser.customerRole);
  });

  test(
    'cancelling Google sign-in does not show an error or create a profile',
    () async {
      final users = _FakeUsersGateway();
      final provider = AuthProvider(
        auth: _GoogleAuthGateway(null),
        users: users,
      );
      addTearDown(provider.dispose);

      final success = await provider.signInWithGoogle();

      expect(success, isFalse);
      expect(provider.error, isNull);
      expect(users.createdProfile, isNull);
    },
  );

  test('profile edits normalize the phone and save delivery details', () async {
    final users = _FakeUsersGateway();
    final provider = AuthProvider.withInitialProfile(
      auth: _ThrowingAuth(FirebaseAuthException(code: 'unused')),
      users: users,
      profile: const AppUser(
        uid: 'customer-1',
        name: 'Maria Clara',
        email: 'maria@example.com',
        phone: '09171234567',
        role: AppUser.customerRole,
      ),
    );
    addTearDown(provider.dispose);

    final ok = await provider.updateProfile(
      name: 'Maria Dela Cruz',
      phone: '+63 917-123-4567',
      address: const CustomerAddress(
        houseNumberStreet: '12 Main St',
        barangay: 'San Isidro',
        city: 'Quezon City',
        province: 'Metro Manila',
      ),
      landmark: 'Near the park',
    );

    expect(ok, isTrue);
    expect(users.updatedProfile?.phone, '09171234567');
    expect(users.updatedProfile?.address.city, 'Quezon City');
    expect(users.updatedProfile?.landmark, 'Near the park');
  });
}

class _ThrowingAuth implements AuthGateway {
  _ThrowingAuth(this.exception);

  final FirebaseAuthException exception;
  int registerCalls = 0;

  @override
  User? get currentUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  Future<User> register(String email, String password) {
    registerCalls += 1;
    throw exception;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<User> signIn(String email, String password) async =>
      throw UnimplementedError();

  @override
  Future<User?> signInWithGoogle() async => throw exception;
}

class _GoogleAuthGateway implements AuthGateway {
  _GoogleAuthGateway(this.googleUser);

  final User? googleUser;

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
  Future<User?> signInWithGoogle() async => googleUser;
}

class _FakeFirebaseUser implements User {
  _FakeFirebaseUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });

  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUsersGateway implements UsersGateway {
  AppUser? updatedProfile;
  AppUser? createdProfile;

  @override
  Future<AppUser?> getProfile(String uid) async =>
      createdProfile?.uid == uid ? createdProfile : null;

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
  Future<void> updateProfile(AppUser user) async {
    updatedProfile = user;
  }
}
