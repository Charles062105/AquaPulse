import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Translates Firebase and network exceptions into user-friendly error messages.
class ErrorMapper {
  ErrorMapper._();

  static String mapAuthError(Object error) {
    if (error is GoogleSignInException) {
      switch (error.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          return 'Google sign-in was cancelled.';
        case GoogleSignInExceptionCode.clientConfigurationError:
          return 'Google Sign-In is not configured properly. Check Firebase SHA-1 and Google provider settings.';
        case GoogleSignInExceptionCode.providerConfigurationError:
        case GoogleSignInExceptionCode.uiUnavailable:
          return 'Google Sign-In is unavailable on this device right now.';
        default:
          return 'Google sign-in failed. Please try again.';
      }
    }

    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'The email address is not formatted correctly.';
        case 'user-disabled':
          return 'This account has been disabled. Please contact support.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password. Please try again.';
        case 'email-already-in-use':
          return 'An account already exists with this email address.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with this email using a different sign-in method.';
        case 'weak-password':
          return 'Your password is too weak. Use at least 8 characters with letters and numbers.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network and try again.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment before trying again.';
        case 'operation-not-allowed':
          return 'This sign-in method is not enabled in Firebase Authentication.';
        default:
          return 'Authentication failed. Please check your details and try again.';
      }
    }

    return mapGeneralError(error);
  }

  static String mapDatabaseError(Object error) {
    if (error is FirebaseException) {
      final code = error.code.toLowerCase();
      if (code.contains('permission') || code == 'permission-denied') {
        return 'Permission denied while accessing Firebase data. Please sign in again or check database rules.';
      }
      if (code.contains('network') || code == 'unavailable') {
        return 'Unable to reach Firebase. Please check your internet connection.';
      }
      return 'Failed to load data from Firebase. Please try again shortly.';
    }

    return mapGeneralError(error);
  }

  static String mapGeneralError(Object error) {
    if (error is SocketException) {
      return 'No internet connection detected. Please check your connection.';
    }
    if (error is TimeoutException) {
      return 'The request timed out. Please check your internet connection.';
    }
    if (error is FirebaseException) {
      if (error.code == 'network-request-failed') {
        return 'No internet connection detected. Please check your connection.';
      }
      return 'A Firebase service error occurred. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}

