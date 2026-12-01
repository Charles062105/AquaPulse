import 'dart:async';

import 'package:aquapulse/models/user_profile.dart';
import 'package:aquapulse/providers/auth_provider.dart';
import 'package:aquapulse/providers/monitoring_provider.dart';
import 'package:aquapulse/services/auth_service.dart';
import 'package:aquapulse/services/database_service.dart';
import 'package:aquapulse/screens/settings_screen.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'profile loading ends with a retryable error when no event arrives',
    () async {
      final database = _PendingProfileDatabase();
      final provider = AuthProvider(
        authService: _FakeAuthService(),
        databaseService: database,
        profileLoadTimeout: const Duration(milliseconds: 10),
      );
      addTearDown(() async {
        provider.dispose();
        await database.profileChanges.close();
      });

      expect(provider.isProfileLoading, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(provider.isProfileLoading, isFalse);
      expect(provider.profileError, contains('Timed out waiting'));
    },
  );

  test('a profile stream event clears loading instead of timing out', () async {
    final database = _PendingProfileDatabase();
    final provider = AuthProvider(
      authService: _FakeAuthService(),
      databaseService: database,
      profileLoadTimeout: const Duration(seconds: 1),
    );
    addTearDown(() async {
      provider.dispose();
      await database.profileChanges.close();
    });

    database.profileChanges.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(provider.isProfileLoading, isFalse);
    expect(provider.profileError, isNull);
  });

  testWidgets('settings content and logout stay available when profile fails', (
    tester,
  ) async {
    final database = _PendingProfileDatabase();
    final authService = _FakeAuthService();
    final auth = AuthProvider(
      authService: authService,
      databaseService: database,
      profileLoadTimeout: const Duration(milliseconds: 10),
    );
    final monitoring = MonitoringProvider(databaseService: database);
    addTearDown(() async {
      auth.dispose();
      monitoring.dispose();
      await database.profileChanges.close();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<MonitoringProvider>.value(value: monitoring),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.text('Notification Preferences'), findsOneWidget);
    expect(find.text('Profile Data Unavailable'), findsOneWidget);
    expect(find.byTooltip('Logout'), findsOneWidget);

    await tester.tap(find.byTooltip('Logout'));
    await tester.pump();

    expect(find.text('Confirm Logout'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Logout'));
    await tester.pump();
    expect(authService.signOutCalls, 1);
  });
}

class _FakeAuthService implements AuthService {
  int signOutCalls = 0;

  @override
  User? get currentUser => _FakeUser();

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUser implements User {
  @override
  String get uid => 'test-user';

  @override
  String? get email => 'test@example.com';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PendingProfileDatabase implements DatabaseService {
  final StreamController<UserProfile?> profileChanges =
      StreamController<UserProfile?>.broadcast();

  @override
  Stream<UserProfile?> watchUserProfile(String uid) => profileChanges.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
