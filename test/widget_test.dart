import 'package:aquapulse/models/app_notification.dart';
import 'package:aquapulse/models/device_status.dart';
import 'package:aquapulse/models/history_record.dart';
import 'package:aquapulse/models/sensor_reading.dart';
import 'package:aquapulse/models/user_profile.dart';
import 'package:aquapulse/providers/auth_provider.dart';
import 'package:aquapulse/screens/splash_screen.dart';
import 'package:aquapulse/utils/app_theme.dart';
import 'package:aquapulse/utils/error_mapper.dart';
import 'package:aquapulse/utils/sensor_rules.dart';
import 'package:aquapulse/utils/validators.dart';
import 'package:aquapulse/widgets/google_sign_in_button.dart';
import 'package:aquapulse/widgets/temperature_chart.dart';
import 'package:aquapulse/widgets/thermometer_visual.dart';
import 'package:aquapulse/widgets/water_tank_visual.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  group('SensorRules.classifyWaterLevel', () {
    test('returns LOW when all three switches are OFF', () {
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: false,
          middleSwitch: false,
          highSwitch: false,
        ),
        WaterLevelCategory.low,
      );
    });

    test('returns LOW-MODERATE when only lowSwitch is ON', () {
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: true,
          middleSwitch: false,
          highSwitch: false,
        ),
        WaterLevelCategory.lowModerate,
      );
    });

    test('returns NORMAL when low and middle are ON and high is OFF', () {
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: true,
          middleSwitch: true,
          highSwitch: false,
        ),
        WaterLevelCategory.normal,
      );
    });

    test('returns NEARLY FULL when all three switches are ON', () {
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: true,
          middleSwitch: true,
          highSwitch: true,
        ),
        WaterLevelCategory.nearlyFull,
      );
    });

    test('returns SENSOR ERROR for invalid or missing switch combinations', () {
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: false,
          middleSwitch: true,
          highSwitch: false,
        ),
        WaterLevelCategory.sensorError,
      );
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: false,
          middleSwitch: false,
          highSwitch: true,
        ),
        WaterLevelCategory.sensorError,
      );
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: true,
          middleSwitch: false,
          highSwitch: true,
        ),
        WaterLevelCategory.sensorError,
      );
      expect(
        SensorRules.classifyWaterLevel(
          lowSwitch: null,
          middleSwitch: true,
          highSwitch: false,
        ),
        WaterLevelCategory.sensorError,
      );
    });
  });

  group('SensorRules.classifyTemperature', () {
    test('handles boundaries and invalid values accurately', () {
      expect(
        SensorRules.classifyTemperature(19.9),
        TemperatureCategory.tooCold,
      );
      expect(
        SensorRules.classifyTemperature(20.0),
        TemperatureCategory.normal,
      );
      expect(
        SensorRules.classifyTemperature(28.5),
        TemperatureCategory.normal,
      );
      expect(
        SensorRules.classifyTemperature(35.0),
        TemperatureCategory.normal,
      );
      expect(
        SensorRules.classifyTemperature(35.1),
        TemperatureCategory.tooHot,
      );
      expect(
        SensorRules.classifyTemperature(null),
        TemperatureCategory.sensorUnavailable,
      );
      expect(
        SensorRules.classifyTemperature(double.nan),
        TemperatureCategory.sensorUnavailable,
      );
    });
  });

  group('SensorRules connectivity & stale detection', () {
    test('evaluates ONLINE within 30s and OFFLINE past 30s', () {
      final now = DateTime(2026, 12, 1, 12, 0, 30);
      expect(
        SensorRules.classifyDeviceConnectivity(
          hasEvaluatedOnce: false,
          lastSeen: null,
          now: now,
        ),
        DeviceConnectionState.connecting,
      );
      expect(
        SensorRules.classifyDeviceConnectivity(
          hasEvaluatedOnce: true,
          lastSeen: DateTime(2026, 12, 1, 12, 0, 0),
          now: now,
        ),
        DeviceConnectionState.online,
      );
      expect(
        SensorRules.classifyDeviceConnectivity(
          hasEvaluatedOnce: true,
          lastSeen: DateTime(2026, 12, 1, 11, 59, 59),
          now: now,
        ),
        DeviceConnectionState.offline,
      );
    });

    test('detects stale readings beyond 60s', () {
      final now = DateTime(2026, 12, 1, 12, 2, 0);
      expect(
        SensorRules.isDataStale(
          DateTime(2026, 12, 1, 12, 1, 0),
          now: now,
        ),
        isFalse,
      );
      expect(
        SensorRules.isDataStale(
          DateTime(2026, 12, 1, 12, 0, 59),
          now: now,
        ),
        isTrue,
      );
    });
  });

  group('Models safe parsing', () {
    test('SensorReading parses malformed/partial fields safely', () {
      final reading = SensorReading.fromMap({
        'lowSwitch': 1,
        'middleSwitch': 'true',
        'highSwitch': 'OFF',
        'temperature': '36.2',
        'timestamp': 1796112000,
      });

      expect(reading.waterLevelCategory, WaterLevelCategory.normal);
      expect(reading.temperatureCategory, TemperatureCategory.tooHot);
      expect(reading.timestamp, isNotNull);
    });

    test('DeviceStatus, AppNotification, and UserProfile round-trip safely', () {
      final device = DeviceStatus.fromMap({'status': 'ONLINE', 'lastSeen': 0});
      expect(device.lastSeen, isNull);

      final notification = AppNotification.fromMap('n1', {
        'title': 'High Temp',
        'description': 'Above 35C',
        'type': 'TEMPERATURE_WARNING',
        'timestamp': 1796112000000,
        'isRead': false,
      });
      expect(notification.type, NotificationType.temperatureWarning);
      expect(notification.isRead, isFalse);

      final profile = UserProfile.fromMap('u1', {
        'firstName': 'Ada',
        'lastName': 'Lovelace',
        'email': 'ada@example.com',
        'notificationPreferences': {'lowWater': false},
      });
      expect(profile.fullName, 'Ada Lovelace');
      expect(profile.notificationPreferences.lowWater, isFalse);
      expect(profile.notificationPreferences.nearlyFull, isTrue);
    });
  });

  group('Validators', () {
    test('validates email and password rules', () {
      expect(Validators.email('invalid'), isNotNull);
      expect(Validators.email('user@aquapulse.app'), isNull);
      expect(Validators.registrationPassword('short1'), isNotNull);
      expect(Validators.registrationPassword('abcdefgh'), isNotNull);
      expect(Validators.registrationPassword('AquaPulse1'), isNull);
      expect(Validators.confirmPassword('AquaPulse2', 'AquaPulse1'), isNotNull);
      expect(Validators.confirmPassword('AquaPulse1', 'AquaPulse1'), isNull);
    });
  });

  group('Core widget smoke tests', () {
    testWidgets('SplashScreen renders loading and error retry state', (
      tester,
    ) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SplashScreen(
            isInitializing: false,
            errorMessage: 'Missing google-services.json',
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(find.text('AquaPulse'), findsOneWidget);
      expect(find.text('Initialization Failed'), findsOneWidget);
      await tester.tap(find.text('Retry Initialization'));
      expect(retried, isTrue);
    });

    testWidgets('WaterTankVisual, ThermometerVisual, and Chart render cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const WaterTankVisual(
                    category: WaterLevelCategory.normal,
                    lowSwitch: true,
                    middleSwitch: true,
                    highSwitch: false,
                  ),
                  const ThermometerVisual(
                    temperature: 26.5,
                    category: TemperatureCategory.normal,
                  ),
                  TemperatureHistoryChart(
                    records: [
                      HistoryRecord(
                        id: 'h1',
                        lowSwitch: true,
                        middleSwitch: true,
                        highSwitch: false,
                        temperature: 25.0,
                        timestamp: DateTime(2026, 12, 1, 10, 0),
                      ),
                      HistoryRecord(
                        id: 'h2',
                        lowSwitch: true,
                        middleSwitch: true,
                        highSwitch: false,
                        temperature: 26.5,
                        timestamp: DateTime(2026, 12, 1, 11, 0),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('26.5 °C'), findsOneWidget);
      expect(find.text('Low Switch'), findsOneWidget);
      expect(find.text('Middle Switch'), findsOneWidget);
      expect(find.text('High Switch'), findsOneWidget);
    });

    testWidgets('GoogleSignInButton renders and invokes callback', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: GoogleSignInButton(
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Continue with Google'), findsOneWidget);
      await tester.tap(find.text('Continue with Google'));
      expect(tapped, isTrue);
    });
  });

  group('Google Sign-In helpers', () {
    test('splitDisplayName splits multi-word and single-word names', () {
      expect(
        AuthProvider.splitDisplayName('Juan Dela Cruz'),
        ('Juan', 'Dela Cruz'),
      );
      expect(AuthProvider.splitDisplayName('Ada'), ('Ada', ''));
      expect(AuthProvider.splitDisplayName(null), ('', ''));
    });

    test('ErrorMapper maps GoogleSignInException codes cleanly', () {
      const configError = GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
        description: 'Missing SHA1',
      );
      expect(
        ErrorMapper.mapAuthError(configError),
        contains('SHA-1'),
      );
    });
  });
}
