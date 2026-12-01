import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/app_config.dart';
import '../utils/error_mapper.dart';

/// Manages Firebase authentication state and the authenticated user's profile.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this._authService,
    required this._databaseService,
    this._profileLoadTimeout = AppConfig.connectionCheckTimeout,
  }) {
    _listenToAuthChanges();
  }

  final AuthService _authService;
  final DatabaseService _databaseService;
  final Duration _profileLoadTimeout;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<UserProfile?>? _profileSubscription;
  Timer? _profileLoadTimer;
  int _profileRequestId = 0;

  User? _firebaseUser;
  UserProfile? _userProfile;
  String? _profileUid;
  bool _isAuthBusy = false;
  bool _isProfileLoading = false;
  String? _errorMessage;
  String? _profileError;

  User? get firebaseUser => _firebaseUser;
  bool get isAuthenticated => _firebaseUser != null;
  UserProfile? get userProfile => _userProfile;
  bool get isAuthBusy => _isAuthBusy;
  bool get isProfileLoading => _isProfileLoading;
  String? get errorMessage => _errorMessage;
  String? get profileError => _profileError;

  NotificationPreferences get notificationPreferences =>
      _userProfile?.notificationPreferences ?? const NotificationPreferences();

  void _listenToAuthChanges() {
    _firebaseUser = _authService.currentUser;
    if (_firebaseUser != null) {
      _subscribeToUserProfile(_firebaseUser!.uid);
    }

    _authSubscription = _authService.authStateChanges.listen((user) {
      _firebaseUser = user;
      if (user == null) {
        _profileRequestId++;
        _cancelProfileLoadTimer();
        _profileSubscription?.cancel();
        _profileSubscription = null;
        _userProfile = null;
        _profileUid = null;
        _isProfileLoading = false;
        _profileError = null;
        notifyListeners();
      } else {
        _subscribeToUserProfile(user.uid);
        notifyListeners();
      }
    });
  }

  void _subscribeToUserProfile(String uid) {
    _profileRequestId++;
    final requestId = _profileRequestId;
    if (_profileUid != uid) {
      _userProfile = null;
      _profileUid = uid;
    }
    _profileSubscription?.cancel();
    _profileSubscription = null;
    _cancelProfileLoadTimer();
    _isProfileLoading = true;
    _profileError = null;
    notifyListeners();

    _profileLoadTimer = Timer(_profileLoadTimeout, () {
      if (requestId != _profileRequestId || !_isProfileLoading) return;
      _isProfileLoading = false;
      _profileError = 'Timed out waiting for your Firebase profile. Check your connection, Realtime Database URL, and /users access rules, then retry.';
      notifyListeners();
    });

    try {
      _profileSubscription = _databaseService
          .watchUserProfile(uid)
          .listen(
            (profile) {
              if (requestId != _profileRequestId) return;
              _cancelProfileLoadTimer();
              _userProfile = profile;
              _isProfileLoading = false;
              _profileError = null;
              notifyListeners();
            },
            onError: (Object error) {
              if (requestId != _profileRequestId) return;
              _cancelProfileLoadTimer();
              _isProfileLoading = false;
              _profileError = ErrorMapper.mapDatabaseError(error);
              notifyListeners();
            },
            onDone: () {
              if (requestId != _profileRequestId || !_isProfileLoading) return;
              _cancelProfileLoadTimer();
              _isProfileLoading = false;
              _profileError = 'The Firebase profile listener closed before returning data. Retry to reconnect.';
              notifyListeners();
            },
          );
    } catch (error) {
      if (requestId != _profileRequestId) return;
      _cancelProfileLoadTimer();
      _isProfileLoading = false;
      _profileError = ErrorMapper.mapDatabaseError(error);
      notifyListeners();
    }
  }

  void _cancelProfileLoadTimer() {
    _profileLoadTimer?.cancel();
    _profileLoadTimer = null;
  }

  void refreshProfileSubscription() {
    final uid = _firebaseUser?.uid;
    if (uid != null) {
      _subscribeToUserProfile(uid);
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _isAuthBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapAuthError(e);
      return false;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    _isAuthBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        _errorMessage = 'Account creation did not return a valid user.';
        return false;
      }

      final profile = UserProfile(
        uid: user.uid,
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        notificationPreferences: const NotificationPreferences(),
      );

      try {
        await _databaseService.saveUserProfile(profile);
        _userProfile = profile;
      } catch (dbError) {
        _errorMessage = ErrorMapper.mapDatabaseError(dbError);
        return false;
      }
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapAuthError(e);
      return false;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithGoogle() async {
    _isAuthBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.signInWithGoogle();
      if (credential == null) {
        // User cancelled the Google account selector.
        return false;
      }

      final user = credential.user;
      if (user != null) {
        await _ensureUserProfileForGoogleUser(user);
      }
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapAuthError(e);
      return false;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> _ensureUserProfileForGoogleUser(User user) async {
    try {
      final existing = await _databaseService.fetchUserProfileOnce(user.uid);
      if (existing != null) {
        _userProfile = existing;
        return;
      }

      final (firstName, lastName) = splitDisplayName(user.displayName);
      final profile = UserProfile(
        uid: user.uid,
        firstName: firstName,
        lastName: lastName,
        email: user.email ?? '',
        notificationPreferences: const NotificationPreferences(),
      );
      await _databaseService.saveUserProfile(profile);
      _userProfile = profile;
    } catch (dbError) {
      // Keep the authenticated session active and surface DB issue on Settings.
      _profileError = ErrorMapper.mapDatabaseError(dbError);
    }
  }

  /// Splits a Google display name into `(firstName, lastName)`.
  static (String, String) splitDisplayName(String? displayName) {
    final trimmed = displayName?.trim() ?? '';
    if (trimmed.isEmpty) return ('', '');
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return (parts.first, '');
    return (parts.first, parts.sublist(1).join(' '));
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    _isAuthBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.sendPasswordResetEmail(email: email);
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapAuthError(e);
      return false;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String firstName,
    required String lastName,
  }) async {
    final uid = _firebaseUser?.uid;
    if (uid == null) return false;

    _errorMessage = null;
    try {
      if (_userProfile == null) {
        final newProfile = UserProfile(
          uid: uid,
          firstName: firstName.trim(),
          lastName: lastName.trim(),
          email: _firebaseUser?.email ?? '',
          notificationPreferences: const NotificationPreferences(),
        );
        await _databaseService.saveUserProfile(newProfile);
      } else {
        await _databaseService.updateUserProfile(
          uid: uid,
          firstName: firstName,
          lastName: lastName,
        );
      }
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapDatabaseError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateNotificationPreferences(
    NotificationPreferences preferences,
  ) async {
    final uid = _firebaseUser?.uid;
    if (uid == null) return false;

    _errorMessage = null;
    try {
      if (_userProfile == null) {
        final fallback = UserProfile(
          uid: uid,
          firstName: '',
          lastName: '',
          email: _firebaseUser?.email ?? '',
          notificationPreferences: preferences,
        );
        await _databaseService.saveUserProfile(fallback);
      } else {
        await _databaseService.updateNotificationPreferences(
          uid: uid,
          preferences: preferences,
        );
      }
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapDatabaseError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signOut() async {
    _errorMessage = null;
    try {
      await _authService.signOut();
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapAuthError(e);
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _profileRequestId++;
    _cancelProfileLoadTimer();
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
