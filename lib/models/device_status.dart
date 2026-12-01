import '../utils/sensor_rules.dart';

/// Represents ESP32 device connectivity metadata read from Firebase `/device`.
class DeviceStatus {
  const DeviceStatus({this.rawStatus, this.lastSeen});

  final String? rawStatus;
  final DateTime? lastSeen;

  bool get isReportedOnline => rawStatus?.trim().toUpperCase() == 'ONLINE';

  bool hasFreshHeartbeat({DateTime? now}) {
    final heartbeat = lastSeen;
    if (heartbeat == null) return false;
    return SensorRules.classifyDeviceConnectivity(
          hasEvaluatedOnce: true,
          lastSeen: heartbeat,
          now: now,
        ) ==
        DeviceConnectionState.online;
  }

  bool isOnline({DateTime? now}) =>
      isReportedOnline && hasFreshHeartbeat(now: now);

  factory DeviceStatus.fromMap(Map<String, dynamic> map) {
    return DeviceStatus(
      rawStatus: map['status']?.toString(),
      lastSeen: SensorRules.parseTimestamp(map['lastSeen']),
    );
  }

  /// Evaluates connectivity primarily from the heartbeat [lastSeen] timestamp.
  DeviceConnectionState evaluateConnectionState({
    required bool hasEvaluatedOnce,
    DateTime? now,
  }) {
    if (hasEvaluatedOnce && !isReportedOnline) {
      return DeviceConnectionState.offline;
    }
    return SensorRules.classifyDeviceConnectivity(
      hasEvaluatedOnce: hasEvaluatedOnce,
      lastSeen: lastSeen,
      now: now,
    );
  }
}
