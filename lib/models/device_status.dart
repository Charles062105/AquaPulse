import '../utils/sensor_rules.dart';

/// Represents ESP32 device connectivity metadata read from Firebase `/device`.
class DeviceStatus {
  const DeviceStatus({
    this.rawStatus,
    this.lastSeen,
  });

  final String? rawStatus;
  final DateTime? lastSeen;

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
    return SensorRules.classifyDeviceConnectivity(
      hasEvaluatedOnce: hasEvaluatedOnce,
      lastSeen: lastSeen,
      now: now,
    );
  }
}

