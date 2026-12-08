import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:aquera/app/validators.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/services/auth_service.dart' show AuthGateway;
import 'package:aquera/core/services/users_service.dart' show UsersGateway;

enum AuthProfileState {
  loading,
  signedOut,
  loadingProfile,
  ready,
  missingProfile,
  profileError,
}

class AuthProvider extends ChangeNotifier {
  final AuthGateway _authService;
  final UsersGateway _usersService;
  late final StreamSubscription<User?> _subscription;

  User? _user;
  AppUser? _profile;
  AuthProfileState _profileState = AuthProfileState.loading;
  bool _loading = false;
  String? _error;
  int _sessionVersion = 0;
  bool _profileWriteInProgress = false;
  bool _disposed = false;

  AuthProvider({required AuthGateway auth, required UsersGateway users})
    : _authService = auth,
      _usersService = users {
    _subscription = _authService.authStateChanges.listen(
      _handleAuthChange,
      onError: (Object error) {
        _profileState = AuthProfileState.profileError;
        _error = 'Unable to check your sign-in state. Please try again.';
        _notify();
      },
    );
    _handleAuthChange(_authService.currentUser);
  }

  factory AuthProvider.withInitialProfile({
    required AuthGateway auth,
    required UsersGateway users,
    required AppUser profile,
  }) {
    return AuthProvider._withProfile(auth, users, profile);
  }

  AuthProvider._withProfile(
    AuthGateway auth,
    UsersGateway users,
    AppUser profile,
  ) : _authService = auth,
      _usersService = users,
      _profile = profile,
      _profileState = AuthProfileState.ready {
    _subscription = const Stream<User?>.empty().listen((_) {});
  }

  User? get user => _user;
  AppUser? get profile => _profile;
  AuthProfileState get profileState => _profileState;
  bool get loading => _loading;
  String? get error => _error;

  Future<bool> signIn(String email, String password) {
    return _run(() async {
      await _authService.signIn(email, password);
    });
  }

  Future<bool> signInWithGoogle() async {
    _profileWriteInProgress = true;
    var cancelled = false;
    var success = false;
    try {
      success = await _run(() async {
        final user = await _authService.signInWithGoogle();
        if (user == null) {
          cancelled = true;
          return;
        }

        final email = user.email?.trim() ?? '';
        if (email.isEmpty) {
          throw StateError(
            'Google did not provide an email address. Try another account.',
          );
        }

        var profile = await _usersService.getProfile(user.uid);
        if (profile == null) {
          final displayName = user.displayName?.trim() ?? '';
          final fallbackName = email.split('@').first;
          final rawName = displayName.isEmpty ? fallbackName : displayName;
          final name = rawName.substring(
            0,
            rawName.length > 80 ? 80 : rawName.length,
          );
          await _usersService.createCustomerProfile(
            uid: user.uid,
            name: name.isEmpty ? 'Customer' : name,
            email: email,
          );
          profile = await _usersService.getProfile(user.uid);
        }

        _user = user;
        _profile = profile;
        _profileState = profile == null
            ? AuthProfileState.missingProfile
            : AuthProfileState.ready;
        _notify();
      });
    } finally {
      _profileWriteInProgress = false;
    }

    if (!success) {
      final pendingError = _error;
      await _handleAuthChange(_authService.currentUser);
      if (pendingError != null) {
        _error = pendingError;
        _notify();
      }
    }
    return success && !cancelled;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String contactNumber,
    CustomerAddress address = const CustomerAddress(),
    String landmark = '',
    String deliveryInstructions = '',
  }) async {
    final nameError = Validators.fullName(name);
    if (nameError != null) {
      _error = nameError;
      _notify();
      return false;
    }

    final phone = Validators.normalizePhilippineMobile(contactNumber);
    if (phone == null) {
      _error = 'Enter a valid Philippine mobile number, such as 09XXXXXXXXX.';
      _notify();
      return false;
    }

    _profileWriteInProgress = true;
    User? createdUser;
    final ok = await _run(() async {
      final user = await _authService.register(email, password);
      createdUser = user;
      await _usersService.createCustomerProfile(
        uid: user.uid,
        name: name,
        email: user.email ?? email,
        phone: phone,
        address: address,
        landmark: landmark,
        deliveryInstructions: deliveryInstructions,
      );
      _user = user;
      _profile = await _usersService.getProfile(user.uid);
      _profileState = _profile == null
          ? AuthProfileState.missingProfile
          : AuthProfileState.ready;
      _notify();
    });
    _profileWriteInProgress = false;
    if (!ok) {
      final pendingError = _error;
      if (createdUser != null) {
        await _rollbackRegistration(createdUser!);
      }
      await _handleAuthChange(_authService.currentUser);
      if (pendingError != null) {
        _error = pendingError;
        _notify();
      }
    }
    return ok;
  }

  Future<void> _rollbackRegistration(User user) async {
    try {
      await user.delete();
    } catch (_) {
      try {
        await _authService.signOut();
      } catch (_) {
        // The profile failure remains the primary error for the registration form.
      }
    }
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _authService.sendPasswordReset(email));
  }

  Future<bool> updateProfile({
    required String name,
    required String phone,
    CustomerAddress address = const CustomerAddress(),
    String landmark = '',
    String deliveryInstructions = '',
  }) {
    final profile = _profile;
    if (profile == null) {
      _error = 'Your profile is not available.';
      _notify();
      return Future.value(false);
    }
    final nameError = Validators.fullName(name);
    if (nameError != null) {
      _error = nameError;
      _notify();
      return Future.value(false);
    }
    final normalizedPhone = phone.trim().isEmpty
        ? ''
        : Validators.normalizePhilippineMobile(phone);
    if (normalizedPhone == null) {
      _error = 'Enter a valid Philippine mobile number, such as 09XXXXXXXXX.';
      _notify();
      return Future.value(false);
    }
    return _run(() async {
      final trimmedAddress = CustomerAddress(
        houseNumberStreet: address.houseNumberStreet.trim(),
        barangay: address.barangay.trim(),
        city: address.city.trim(),
        province: address.province.trim(),
        country: address.country.trim().isEmpty
            ? 'Philippines'
            : address.country.trim(),
        zipCode: address.zipCode.trim(),
      );
      final updated = profile.copyWith(
        name: name.trim(),
        phone: normalizedPhone,
        address: trimmedAddress,
        landmark: landmark.trim(),
        deliveryInstructions: deliveryInstructions.trim(),
      );
      await _usersService.updateProfile(updated);
      _profile = updated;
      _notify();
    });
  }

  Future<bool> recoverCustomerProfile() {
    final user = _user;
    if (user == null) return Future.value(false);
    final email = user.email ?? '';
    final displayName = user.displayName?.trim() ?? '';
    final fallbackName = email.contains('@')
        ? email.substring(0, email.indexOf('@'))
        : 'Customer';
    final rawName = displayName.isEmpty ? fallbackName : displayName;
    final recoveredName = rawName.length > 80
        ? rawName.substring(0, 80)
        : rawName;
    return _run(() async {
      await _usersService.createCustomerProfile(
        uid: user.uid,
        name: recoveredName.isEmpty ? 'Customer' : recoveredName,
        email: email,
      );
      _profile = await _usersService.getProfile(user.uid);
      _profileState = _profile == null
          ? AuthProfileState.missingProfile
          : AuthProfileState.ready;
      _notify();
    });
  }

  Future<bool> signOut() => _run(_authService.signOut);

  Future<void> reloadProfile() async {
    await _handleAuthChange(_authService.currentUser);
  }

  Future<void> _handleAuthChange(User? user) async {
    if (_profileWriteInProgress) {
      _user = user;
      return;
    }
    final version = ++_sessionVersion;
    _user = user;
    _profile = null;
    _error = null;
    if (user == null) {
      _profileState = AuthProfileState.signedOut;
      _notify();
      return;
    }

    _profileState = AuthProfileState.loadingProfile;
    _notify();
    try {
      final profile = await _usersService.getProfile(user.uid);
      if (_disposed || version != _sessionVersion) return;
      _profile = profile;
      _profileState = profile == null
          ? AuthProfileState.missingProfile
          : AuthProfileState.ready;
    } on FormatException {
      if (_disposed || version != _sessionVersion) return;
      _profileState = AuthProfileState.profileError;
      _error = 'Your profile is incomplete or invalid. Contact support.';
    } on FirebaseException {
      if (_disposed || version != _sessionVersion) return;
      _profileState = AuthProfileState.profileError;
      _error = 'Unable to load your profile. Check your connection and retry.';
    }
    _notify();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    _notify();
    try {
      await action();
      return true;
    } on FirebaseException catch (error) {
      _error = _readableError(error);
      return false;
    } on StateError catch (error) {
      _error = error.message;
      return false;
    } on FormatException {
      _error = 'Your profile is incomplete or invalid. Contact support.';
      return false;
    } finally {
      _loading = false;
      _notify();
    }
  }

  String _readableError(FirebaseException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'An account with this email already exists. Sign in instead.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'That password is too weak. Use at least 8 characters with letters and numbers.';
      case 'network-request-failed':
      case 'unavailable':
        return 'Network problem. Check your connection and try again.';
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a moment and try again.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'permission-denied':
        return 'We could not save your profile. Check your connection and Firestore access, then try again.';
      case 'google-sign-out-failed':
        return 'Google sign-out could not be completed. Check your connection and try again.';
      case 'google-sign-in-failed':
        return 'Google sign-in could not be completed. Check that Google is enabled for this Firebase app, then try again.';
      case 'account-exists-with-different-credential':
        return 'This email is already linked to another sign-in method. Sign in with that method instead.';
      case 'operation-not-allowed':
        return 'Google sign-in is not enabled for this app. Contact the app administrator.';
      default:
        return 'The request could not be completed. Please try again.';
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
