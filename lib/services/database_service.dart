import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

import '../models/app_notification.dart';
import '../models/device_status.dart';
import '../models/history_record.dart';
import '../models/sensor_reading.dart';
import '../models/user_profile.dart';
import '../utils/app_config.dart';
import '../utils/sensor_rules.dart';

/// Result of a paginated Firebase Realtime Database history query.
class HistoryPageResult {
  const HistoryPageResult({
    required this.records,
    required this.hasMore,
    this.nextCursorValue,
    this.nextCursorKey,
  });

  final List<HistoryRecord> records;
  final bool hasMore;
  final Object? nextCursorValue;
  final String? nextCursorKey;
}

/// Handles all Firebase Realtime Database reads and user-owned writes.
///
/// Data ownership rule:
/// - Reads hardware/manual telemetry from `/current`, `/device`, `/history`.
/// - Never writes hardware sensor readings to `/current`, `/device`, or `/history`.
/// - Only writes user-owned data under `/users/{uid}` and `/notifications/{uid}`.
class DatabaseService {
  DatabaseService({FirebaseDatabase? database})
    : _database = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _database;

  DatabaseReference get _currentRef => _database.ref(AppConfig.currentPath);
  DatabaseReference get _deviceRef => _database.ref(AppConfig.devicePath);
  DatabaseReference get _historyRef => _database.ref(AppConfig.historyPath);

  /// Waits for RTDB's connection monitor to confirm a live server connection.
  Future<bool> checkFirebaseConnectivity({
    Duration timeout = AppConfig.connectionCheckTimeout,
  }) async {
    try {
      return await _database
          .ref('.info/connected')
          .onValue
          .map((event) => event.snapshot.value == true)
          .firstWhere((isConnected) => isConnected)
          .timeout(timeout);
    } on TimeoutException {
      return false;
    }
  }

  /// Real-time RTDB connection state, independent of ESP32 availability.
  Stream<bool> watchFirebaseConnectivity() {
    return _watch(
      () => _database
          .ref('.info/connected')
          .onValue
          .map((event) => event.snapshot.value == true),
      operation: 'Firebase connection state',
    );
  }

  /// Real-time stream of `/current`.
  Stream<SensorReading?> watchCurrentSensor() {
    return _watch(
      () => _currentRef.onValue.map((event) {
        final raw = event.snapshot.value;
        if (raw == null) return null;
        final map = SensorRules.asStringMap(raw);
        if (map == null) return null;
        return SensorReading.fromMap(map);
      }),
      operation: '/current sensor data',
    );
  }

  /// Fetches the latest `/current` value for an explicit connection check.
  Future<SensorReading?> fetchCurrentSensorOnce() async {
    final snapshot = await _currentRef.get().timeout(
      AppConfig.databaseRequestTimeout,
    );
    final map = SensorRules.asStringMap(snapshot.value);
    return map == null ? null : SensorReading.fromMap(map);
  }

  /// Real-time stream of `/device`.
  Stream<DeviceStatus?> watchDeviceStatus() {
    return _watch(
      () => _deviceRef.onValue.map((event) {
        final raw = event.snapshot.value;
        if (raw == null) return null;
        final map = SensorRules.asStringMap(raw);
        if (map == null) return null;
        return DeviceStatus.fromMap(map);
      }),
      operation: '/device status',
    );
  }

  /// Fetches the latest `/device` value for an explicit connection check.
  Future<DeviceStatus?> fetchDeviceStatusOnce() async {
    final snapshot = await _deviceRef.get().timeout(
      AppConfig.databaseRequestTimeout,
    );
    final map = SensorRules.asStringMap(snapshot.value);
    return map == null ? null : DeviceStatus.fromMap(map);
  }

  /// Real-time stream of recent `/history` records for charts and recent activity.
  Stream<List<HistoryRecord>> watchRecentHistory({
    int limit = AppConfig.chartHistoryLimit,
  }) {
    return _watch(
      () => _historyRef
          .orderByChild('timestamp')
          .limitToLast(limit)
          .onValue
          .map((event) {
            final records = <HistoryRecord>[];
            for (final child in event.snapshot.children) {
              final map = SensorRules.asStringMap(child.value);
              if (map == null) continue;
              final key = child.key;
              if (key == null) continue;
              records.add(HistoryRecord.fromMap(key, map));
            }
            records.sort((a, b) {
              final aMs = a.timestamp?.millisecondsSinceEpoch ?? 0;
              final bMs = b.timestamp?.millisecondsSinceEpoch ?? 0;
              return aMs.compareTo(bMs);
            });
            return records;
          }),
      operation: '/history records',
    );
  }

  /// Fetches a paginated batch of `/history` records ordered by `timestamp`.
  ///
  /// Fetches `limit + 1` records to accurately determine whether older entries
  /// remain without loading the entire `/history` node.
  Future<HistoryPageResult> fetchHistoryPage({
    int limit = AppConfig.historyPageSize,
    Object? endBeforeValue,
    String? endBeforeKey,
  }) async {
    Query query = _historyRef.orderByChild('timestamp');
    if (endBeforeValue != null) {
      query = query.endBefore(endBeforeValue, key: endBeforeKey);
    }
    query = query.limitToLast(limit + 1);

    final snapshot = await query.get().timeout(
      AppConfig.databaseRequestTimeout,
    );
    if (!snapshot.exists) {
      return const HistoryPageResult(records: [], hasMore: false);
    }

    final items = <_RawHistoryEntry>[];
    for (final child in snapshot.children) {
      final key = child.key;
      final map = SensorRules.asStringMap(child.value);
      if (key == null || map == null) continue;
      items.add(
        _RawHistoryEntry(
          key: key,
          rawTimestamp: map['timestamp'],
          record: HistoryRecord.fromMap(key, map),
        ),
      );
    }

    // Sort ascending by timestamp, then key for deterministic pagination cursors.
    items.sort((a, b) {
      final aMs = a.record.timestamp?.millisecondsSinceEpoch ?? 0;
      final bMs = b.record.timestamp?.millisecondsSinceEpoch ?? 0;
      final cmp = aMs.compareTo(bMs);
      return cmp != 0 ? cmp : a.key.compareTo(b.key);
    });

    final hasMore = items.length > limit;
    final pageItems = hasMore ? items.sublist(items.length - limit) : items;

    // Return newest-first for the UI while preserving the oldest item as cursor.
    final oldestItem = pageItems.isNotEmpty ? pageItems.first : null;
    final descendingRecords = pageItems.reversed
        .map((entry) => entry.record)
        .toList();

    return HistoryPageResult(
      records: descendingRecords,
      hasMore: hasMore,
      nextCursorValue: oldestItem?.rawTimestamp,
      nextCursorKey: oldestItem?.key,
    );
  }

  /// Real-time stream of `/users/{uid}`.
  Stream<UserProfile?> watchUserProfile(String uid) {
    return _watch(
      () => _database.ref(AppConfig.userProfilePath(uid)).onValue.map((event) {
        final raw = event.snapshot.value;
        if (raw == null) return null;
        final map = SensorRules.asStringMap(raw);
        if (map == null) return null;
        return UserProfile.fromMap(uid, map);
      }),
      operation: 'user profile',
    );
  }

  /// Fetches `/users/{uid}` once to check if a profile already exists.
  Future<UserProfile?> fetchUserProfileOnce(String uid) async {
    final snapshot = await _database
        .ref(AppConfig.userProfilePath(uid))
        .get()
        .timeout(AppConfig.databaseRequestTimeout);
    if (!snapshot.exists || snapshot.value == null) return null;
    final map = SensorRules.asStringMap(snapshot.value);
    if (map == null) return null;
    return UserProfile.fromMap(uid, map);
  }

  /// Creates or overwrites the initial user profile under `/users/{uid}`.
  Future<void> saveUserProfile(UserProfile profile) {
    return _database
        .ref(AppConfig.userProfilePath(profile.uid))
        .set(profile.toMap())
        .timeout(AppConfig.databaseRequestTimeout);
  }

  /// Updates editable profile fields under `/users/{uid}`.
  Future<void> updateUserProfile({
    required String uid,
    required String firstName,
    required String lastName,
  }) {
    return _database
        .ref(AppConfig.userProfilePath(uid))
        .update({'firstName': firstName.trim(), 'lastName': lastName.trim()})
        .timeout(AppConfig.databaseRequestTimeout);
  }

  /// Saves notification preference toggles under `/users/{uid}/notificationPreferences`.
  Future<void> updateNotificationPreferences({
    required String uid,
    required NotificationPreferences preferences,
  }) {
    return _database
        .ref('${AppConfig.userProfilePath(uid)}/notificationPreferences')
        .set(preferences.toMap())
        .timeout(AppConfig.databaseRequestTimeout);
  }

  /// Real-time stream of user notifications under `/notifications/{uid}`.
  Stream<List<AppNotification>> watchNotifications(String uid) {
    return _watch(
      () => _database
          .ref(AppConfig.userNotificationsPath(uid))
          .orderByChild('timestamp')
          .onValue
          .map((event) {
            final list = <AppNotification>[];
            for (final child in event.snapshot.children) {
              final key = child.key;
              final map = SensorRules.asStringMap(child.value);
              if (key == null || map == null) continue;
              list.add(AppNotification.fromMap(key, map));
            }
            list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
            return list;
          }),
      operation: 'user notifications',
    );
  }

  /// Writes a new notification record under `/notifications/{uid}/{id}`.
  Future<String> createNotification({
    required String uid,
    required String title,
    required String description,
    required NotificationType type,
    DateTime? timestamp,
  }) async {
    final ref = _database.ref(AppConfig.userNotificationsPath(uid)).push();
    final id = ref.key ?? DateTime.now().millisecondsSinceEpoch.toString();
    final notification = AppNotification(
      id: id,
      title: title,
      description: description,
      type: type,
      timestamp: timestamp ?? DateTime.now(),
      isRead: false,
    );
    await ref
        .set(notification.toMap())
        .timeout(AppConfig.databaseRequestTimeout);
    return id;
  }

  /// Marks a single notification as read in Firebase.
  Future<void> markNotificationRead({
    required String uid,
    required String notificationId,
  }) {
    return _database
        .ref(AppConfig.userNotificationItemPath(uid, notificationId))
        .update({'isRead': true})
        .timeout(AppConfig.databaseRequestTimeout);
  }

  /// Marks multiple unread notifications as read in a single multi-path update.
  Future<void> markAllNotificationsRead({
    required String uid,
    required List<String> notificationIds,
  }) {
    if (notificationIds.isEmpty) return Future.value();
    final updates = <String, Object?>{};
    for (final id in notificationIds) {
      updates['$id/isRead'] = true;
    }
    return _database
        .ref(AppConfig.userNotificationsPath(uid))
        .update(updates)
        .timeout(AppConfig.databaseRequestTimeout);
  }

  Stream<T> _watch<T>(
    Stream<T> Function() createStream, {
    required String operation,
  }) {
    late final Stream<T> source;
    try {
      source = createStream();
    } catch (error, stackTrace) {
      return Stream<T>.error(error, stackTrace);
    }

    var receivedFirstEvent = false;
    var initialTimeoutReported = false;
    return source
        .timeout(
          AppConfig.databaseRequestTimeout,
          onTimeout: (sink) {
            if (!receivedFirstEvent && !initialTimeoutReported) {
              initialTimeoutReported = true;
              sink.addError(
                TimeoutException(
                  'Timed out waiting for $operation from Firebase.',
                  AppConfig.databaseRequestTimeout,
                ),
              );
            }
          },
        )
        .map((event) {
          receivedFirstEvent = true;
          return event;
        });
  }
}

class _RawHistoryEntry {
  const _RawHistoryEntry({
    required this.key,
    required this.rawTimestamp,
    required this.record,
  });

  final String key;
  final Object? rawTimestamp;
  final HistoryRecord record;
}
