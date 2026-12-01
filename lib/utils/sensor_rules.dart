import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'app_config.dart';
import 'app_theme.dart';

/// Interpreted categorical water level derived strictly from the 3 float switches.
enum WaterLevelCategory {
  low('LOW', 'Water level is critically low.'),
  lowModerate('LOW-MODERATE', 'Only the low float switch is submerged.'),
  normal('NORMAL', 'Water level is in the normal operating range.'),
  nearlyFull('NEARLY FULL', 'All three float switches are triggered.'),
  sensorError(
    'SENSOR ERROR',
    'Invalid or missing float-switch combination detected.',
  );

  const WaterLevelCategory(this.label, this.description);

  final String label;
  final String description;

  Color get color {
    switch (this) {
      case WaterLevelCategory.low:
        return AppTheme.errorRed;
      case WaterLevelCategory.lowModerate:
        return AppTheme.warningOrange;
      case WaterLevelCategory.normal:
        return AppTheme.successGreen;
      case WaterLevelCategory.nearlyFull:
        return AppTheme.secondaryLightBlue;
      case WaterLevelCategory.sensorError:
        return AppTheme.errorRed;
    }
  }

  /// Visual tier (0..3) used strictly for categorical tank illustration—never volume/depth.
  int get visualTier {
    switch (this) {
      case WaterLevelCategory.low:
        return 0;
      case WaterLevelCategory.lowModerate:
        return 1;
      case WaterLevelCategory.normal:
        return 2;
      case WaterLevelCategory.nearlyFull:
        return 3;
      case WaterLevelCategory.sensorError:
        return 0;
    }
  }
}

/// Temperature status classification based on centralized °C thresholds.
enum TemperatureCategory {
  tooCold('TOO COLD', 'Water temperature is below 20°C.'),
  normal('NORMAL', 'Water temperature is within 20°C to 35°C.'),
  tooHot('TOO HOT', 'Water temperature exceeds 35°C.'),
  sensorUnavailable(
    'SENSOR UNAVAILABLE',
    'Temperature reading is missing or invalid.',
  );

  const TemperatureCategory(this.label, this.description);

  final String label;
  final String description;

  Color get color {
    switch (this) {
      case TemperatureCategory.tooCold:
        return AppTheme.secondaryLightBlue;
      case TemperatureCategory.normal:
        return AppTheme.successGreen;
      case TemperatureCategory.tooHot:
        return AppTheme.errorRed;
      case TemperatureCategory.sensorUnavailable:
        return AppTheme.textMutedGray;
    }
  }
}

/// ESP32 connectivity state evaluated from the Firebase heartbeat timestamp.
enum DeviceConnectionState {
  connecting('CONNECTING'),
  online('ONLINE'),
  offline('OFFLINE');

  const DeviceConnectionState(this.label);

  final String label;

  Color get color {
    switch (this) {
      case DeviceConnectionState.connecting:
        return AppTheme.warningOrange;
      case DeviceConnectionState.online:
        return AppTheme.successGreen;
      case DeviceConnectionState.offline:
        return AppTheme.errorRed;
    }
  }
}

/// User-facing result of an explicit Firebase and ESP32 connection check.
enum ConnectionCheckState {
  disconnected('DISCONNECTED'),
  connecting('CONNECTING'),
  connected('CONNECTED'),
  connectionFailed('CONNECTION_FAILED'),
  deviceOffline('DEVICE_OFFLINE');

  const ConnectionCheckState(this.label);

  final String label;

  Color get color {
    switch (this) {
      case ConnectionCheckState.disconnected:
        return AppTheme.textMutedGray;
      case ConnectionCheckState.deviceOffline:
      case ConnectionCheckState.connectionFailed:
        return AppTheme.errorRed;
      case ConnectionCheckState.connecting:
        return AppTheme.warningOrange;
      case ConnectionCheckState.connected:
        return AppTheme.successGreen;
    }
  }
}

/// Centralized business rules and safe parsing utilities for sensor telemetry.
class SensorRules {
  SensorRules._();

  /// Classifies the water level exclusively from the three float switches.
  ///
  /// Truth table:
  /// - OFF, OFF, OFF -> LOW
  /// - ON,  OFF, OFF -> LOW-MODERATE
  /// - ON,  ON,  OFF -> NORMAL
  /// - ON,  ON,  ON  -> NEARLY FULL
  /// - Any other or missing combination -> SENSOR ERROR
  static WaterLevelCategory classifyWaterLevel({
    required bool? lowSwitch,
    required bool? middleSwitch,
    required bool? highSwitch,
  }) {
    if (lowSwitch == null || middleSwitch == null || highSwitch == null) {
      return WaterLevelCategory.sensorError;
    }

    if (!lowSwitch && !middleSwitch && !highSwitch) {
      return WaterLevelCategory.low;
    }
    if (lowSwitch && !middleSwitch && !highSwitch) {
      return WaterLevelCategory.lowModerate;
    }
    if (lowSwitch && middleSwitch && !highSwitch) {
      return WaterLevelCategory.normal;
    }
    if (lowSwitch && middleSwitch && highSwitch) {
      return WaterLevelCategory.nearlyFull;
    }

    return WaterLevelCategory.sensorError;
  }

  /// Classifies water temperature in °C using centralized thresholds.
  ///
  /// - Null or non-finite -> SENSOR UNAVAILABLE
  /// - Below 20°C -> TOO COLD
  /// - 20°C to 35°C (inclusive) -> NORMAL
  /// - Above 35°C -> TOO HOT
  static TemperatureCategory classifyTemperature(double? temperatureCelsius) {
    if (temperatureCelsius == null ||
        temperatureCelsius.isNaN ||
        temperatureCelsius.isInfinite) {
      return TemperatureCategory.sensorUnavailable;
    }

    if (temperatureCelsius < AppConfig.minNormalTemperatureCelsius) {
      return TemperatureCategory.tooCold;
    }
    if (temperatureCelsius <= AppConfig.maxNormalTemperatureCelsius) {
      return TemperatureCategory.normal;
    }
    return TemperatureCategory.tooHot;
  }

  /// Determines ESP32 connectivity using the heartbeat timestamp.
  ///
  /// Does not rely on a manually stored status string when evaluating connectivity.
  static DeviceConnectionState classifyDeviceConnectivity({
    required bool hasEvaluatedOnce,
    required DateTime? lastSeen,
    DateTime? now,
  }) {
    if (!hasEvaluatedOnce) {
      return DeviceConnectionState.connecting;
    }
    if (lastSeen == null) {
      return DeviceConnectionState.offline;
    }

    final current = now ?? DateTime.now();
    final elapsed = current.difference(lastSeen);

    if (!elapsed.isNegative && elapsed <= AppConfig.heartbeatTimeout) {
      return DeviceConnectionState.online;
    }
    return DeviceConnectionState.offline;
  }

  /// Evaluates whether a sensor reading timestamp exceeds the stale-data timeout.
  static bool isDataStale(DateTime? timestamp, {DateTime? now}) {
    if (timestamp == null) {
      return true;
    }
    final current = now ?? DateTime.now();
    return current.difference(timestamp) > AppConfig.staleDataTimeout;
  }

  /// Safely parses a boolean value from dynamic Firebase data.
  static bool? parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is int) {
      if (value == 1) return true;
      if (value == 0) return false;
      return null;
    }
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1' || normalized == 'on') {
        return true;
      }
      if (normalized == 'false' || normalized == '0' || normalized == 'off') {
        return false;
      }
    }
    return null;
  }

  /// Safely parses a double value from dynamic Firebase data.
  static double? parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      final asDouble = value.toDouble();
      return asDouble.isFinite ? asDouble : null;
    }
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null && parsed.isFinite) {
        return parsed;
      }
    }
    return null;
  }

  /// Safely parses Unix epoch (ms or seconds) or ISO-8601 strings into [DateTime].
  static DateTime? parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is int) {
      if (value <= 0) return null;
      // Values below 100 billion are treated as Unix seconds.
      final millis = value < 100000000000 ? value * 1000 : value;
      return DateTime.fromMillisecondsSinceEpoch(millis);
    }
    if (value is double) {
      if (!value.isFinite || value <= 0) return null;
      final asInt = value.toInt();
      final millis = asInt < 100000000000 ? asInt * 1000 : asInt;
      return DateTime.fromMillisecondsSinceEpoch(millis);
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      final numeric = int.tryParse(trimmed);
      if (numeric != null) {
        return parseTimestamp(numeric);
      }
      return DateTime.tryParse(trimmed)?.toLocal();
    }
    return null;
  }

  /// Safely converts a Firebase dynamic map into `Map<String, dynamic>`.
  static Map<String, dynamic>? asStringMap(dynamic value) {
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return null;
  }

  static String formatTimestamp(DateTime? dateTime) {
    if (dateTime == null) return 'Unknown time';
    return DateFormat('MMM d, yyyy • hh:mm:ss a').format(dateTime.toLocal());
  }

  static String formatShortTime(DateTime? dateTime) {
    if (dateTime == null) return '--:--';
    return DateFormat('HH:mm:ss').format(dateTime.toLocal());
  }

  static String formatRelativeAge(DateTime? dateTime, {DateTime? now}) {
    if (dateTime == null) return 'Never';
    final current = now ?? DateTime.now();
    final diff = current.difference(dateTime);
    if (diff.isNegative || diff.inSeconds < 5) return 'Just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
