import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract interface class AuthGateway {
  User? get currentUser;
  Stream<User?> get authStateChanges;
  Future<User> signIn(String email, String password);
  Future<User?> signInWithGoogle();
  Future<User> register(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

class AuthService implements AuthGateway {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  /// Public Firebase web OAuth client. Android needs this as `serverClientId`
  /// or Google Sign-In returns no ID token and Firebase rejects the credential.
  static const googleServerClientId =
      '364255324993-jph1oqldnfdqu6tm1r400anitc545l1d.apps.googleusercontent.com';

  AuthService({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
    : _auth = auth ?? FirebaseAuth.instance,
      _googleSignIn =
          googleSignIn ??
          GoogleSignIn(serverClientId: googleServerClientId);

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  Future<User> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) throw StateError('Authentication returned no user.');
    return user;
  }

  @override
  Future<User?> signInWithGoogle() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return null;

      final authentication = await account.authentication;
      if (authentication.idToken == null) {
        throw FirebaseAuthException(
          code: 'google-sign-in-failed',
          message: 'Google did not return an ID token.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: authentication.idToken,
        accessToken: authentication.accessToken,
      );
      try {
        final result = await _auth.signInWithCredential(credential);
        final user = result.user;
        if (user == null) {
          throw StateError('Google sign-in returned no authenticated user.');
        }
        return user;
      } on FirebaseAuthException catch (error) {
        if (error.code == 'invalid-credential') {
          throw FirebaseAuthException(
            code: 'google-sign-in-failed',
            message: error.message,
          );
        }
        rethrow;
      }
    } on PlatformException catch (error) {
      if (error.code == 'sign_in_canceled' || error.code == 'canceled') {
        return null;
      }
      throw FirebaseAuthException(
        code: error.code == 'network_error'
            ? 'network-request-failed'
            : 'google-sign-in-failed',
        message: error.message,
      );
    }
  }

  @override
  Future<User> register(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) throw StateError('Registration returned no user.');
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } on PlatformException {
      // A Play services failure must not keep the Firebase session alive.
    }
    await _auth.signOut();
  }
}
