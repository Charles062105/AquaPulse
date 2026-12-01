import 'dart:async';

import 'package:aquapulse/models/device_status.dart';
import 'package:aquapulse/models/history_record.dart';
import 'package:aquapulse/models/sensor_reading.dart';
import 'package:aquapulse/providers/monitoring_provider.dart';
import 'package:aquapulse/providers/notification_provider.dart';
import 'package:aquapulse/services/database_service.dart';
import 'package:aquapulse/services/notification_service.dart';
import 'package:aquapulse/utils/app_config.dart';
import 'package:aquapulse/utils/sensor_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonitoringProvider device connection checks', () {
    late _FakeDatabaseService database;
    late NotificationProvider notifications;
    late MonitoringProvider monitoring;

    setUp(() async {
      database = _FakeDatabaseService();
      notifications = NotificationProvider(
        databaseService: database,
        notificationService: NotificationService(),
      );
      monitoring = MonitoringProvider(databaseService: database);
      monitoring.updateDependencies(
        uid: 'user',
        notificationProvider: notifications,
      );
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      monitoring.dispose();
      notifications.dispose();
      await database.dispose();
    });

    test('Firebase reachable and fresh online ESP32 is CONNECTED', () async {
      database.deviceStatus = _onlineDevice();
      database.currentReading = _validReading();

      await monitoring.connectDevice();

      expect(monitoring.connectionCheckState, ConnectionCheckState.connected);
      expect(monitoring.currentReading, isNotNull);
    });

    test('Firebase reachable but ESP32 offline is DEVICE_OFFLINE', () async {
      database.deviceStatus = const DeviceStatus(
        rawStatus: 'OFFLINE',
        lastSeen: null,
      );

      await monitoring.connectDevice();

      expect(
        monitoring.connectionCheckState,
        ConnectionCheckState.deviceOffline,
      );
    });

    test('Firebase unavailable is CONNECTION_FAILED', () async {
      database.isFirebaseReachable = false;

      await monitoring.connectDevice();

      expect(
        monitoring.connectionCheckState,
        ConnectionCheckState.connectionFailed,
      );
      expect(database.deviceFetchCount, 0);
    });

    test('stale heartbeat is offline even when status says ONLINE', () async {
      database.deviceStatus = DeviceStatus(
        rawStatus: 'ONLINE',
        lastSeen: DateTime.now().subtract(
          AppConfig.heartbeatTimeout + const Duration(seconds: 1),
        ),
      );

      await monitoring.connectDevice();

      expect(
        monitoring.connectionCheckState,
        ConnectionCheckState.deviceOffline,
      );
    });

    test(
      'device reconnect is reflected by the shared status listener',
      () async {
        database.deviceStatus = const DeviceStatus(rawStatus: 'OFFLINE');
        await monitoring.connectDevice();
        expect(
          monitoring.connectionCheckState,
          ConnectionCheckState.deviceOffline,
        );

        database.deviceStatusChanges.add(_onlineDevice());
        await Future<void>.delayed(Duration.zero);

        expect(monitoring.connectionCheckState, ConnectionCheckState.connected);
      },
    );

    test(
      'valid connection with no sensor reading keeps data unavailable',
      () async {
        database.deviceStatus = _onlineDevice();
        database.currentReading = null;

        await monitoring.connectDevice();

        expect(monitoring.connectionCheckState, ConnectionCheckState.connected);
        expect(monitoring.currentReading, isNull);
      },
    );

    test('simultaneous retries share one in-flight check', () async {
      final gate = Completer<bool>();
      database.connectionGate = gate;

      final firstAttempt = monitoring.connectDevice();
      final secondAttempt = monitoring.connectDevice();

      expect(monitoring.isCheckingConnection, isTrue);
      expect(monitoring.connectionCheckState, ConnectionCheckState.connecting);
      expect(database.connectivityCheckCount, 1);
      expect(identical(firstAttempt, secondAttempt), isTrue);

      gate.complete(true);
      await firstAttempt;

      expect(monitoring.isCheckingConnection, isFalse);
      expect(
        monitoring.connectionCheckState,
        ConnectionCheckState.deviceOffline,
      );
    });
  });
}

DeviceStatus _onlineDevice() =>
    DeviceStatus(rawStatus: 'ONLINE', lastSeen: DateTime.now());

SensorReading _validReading() => SensorReading(
  lowSwitch: true,
  middleSwitch: true,
  highSwitch: false,
  temperature: 24.5,
  timestamp: DateTime.now(),
);

class _FakeDatabaseService implements DatabaseService {
  final StreamController<SensorReading?> currentChanges =
      StreamController<SensorReading?>.broadcast();
  final StreamController<DeviceStatus?> deviceStatusChanges =
      StreamController<DeviceStatus?>.broadcast();
  final StreamController<bool> connectivityChanges =
      StreamController<bool>.broadcast();
  final StreamController<List<HistoryRecord>> historyChanges =
      StreamController<List<HistoryRecord>>.broadcast();

  bool isFirebaseReachable = true;
  Completer<bool>? connectionGate;
  DeviceStatus? deviceStatus;
  SensorReading? currentReading;
  int connectivityCheckCount = 0;
  int deviceFetchCount = 0;

  @override
  Stream<SensorReading?> watchCurrentSensor() => currentChanges.stream;

  @override
  Stream<DeviceStatus?> watchDeviceStatus() => deviceStatusChanges.stream;

  @override
  Stream<bool> watchFirebaseConnectivity() => connectivityChanges.stream;

  @override
  Stream<List<HistoryRecord>> watchRecentHistory({int limit = 24}) =>
      historyChanges.stream;

  @override
  Future<bool> checkFirebaseConnectivity({
    Duration timeout = const Duration(seconds: 10),
  }) {
    connectivityCheckCount++;
    return connectionGate?.future ?? Future.value(isFirebaseReachable);
  }

  @override
  Future<DeviceStatus?> fetchDeviceStatusOnce() async {
    deviceFetchCount++;
    return deviceStatus;
  }

  @override
  Future<SensorReading?> fetchCurrentSensorOnce() async => currentReading;

  Future<void> dispose() async {
    await currentChanges.close();
    await deviceStatusChanges.close();
    await connectivityChanges.close();
    await historyChanges.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
