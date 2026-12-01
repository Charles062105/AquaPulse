import 'package:flutter/material.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';

/// Supported AquaPulse notification types.
enum NotificationType {
  lowWater(AppConfig.notificationTypeLowWater, 'Low Water'),
  nearlyFull(AppConfig.notificationTypeNearlyFull, 'Nearly Full'),
  temperatureWarning(
    AppConfig.notificationTypeTemperatureWarning,
    'Temperature Warning',
  ),
  sensorError(AppConfig.notificationTypeSensorError, 'Sensor Error'),
  deviceOffline(AppConfig.notificationTypeDeviceOffline, 'Device Offline');

  const NotificationType(this.code, this.displayName);

  final String code;
  final String displayName;

  Color get color {
    switch (this) {
      case NotificationType.lowWater:
        return AppTheme.errorRed;
      case NotificationType.nearlyFull:
        return AppTheme.secondaryLightBlue;
      case NotificationType.temperatureWarning:
        return AppTheme.warningOrange;
      case NotificationType.sensorError:
        return AppTheme.errorRed;
      case NotificationType.deviceOffline:
        return AppTheme.warningOrange;
    }
  }

  IconData get icon {
    switch (this) {
      case NotificationType.lowWater:
        return Icons.water_drop_outlined;
      case NotificationType.nearlyFull:
        return Icons.waves;
      case NotificationType.temperatureWarning:
        return Icons.thermostat;
      case NotificationType.sensorError:
        return Icons.sensors_off;
      case NotificationType.deviceOffline:
        return Icons.wifi_off;
    }
  }

  static NotificationType fromCode(String? raw) {
    final normalized = raw?.trim().toUpperCase().replaceAll(' ', '_');
    for (final type in NotificationType.values) {
      if (type.code == normalized ||
          type.displayName.toUpperCase().replaceAll(' ', '_') == normalized) {
        return type;
      }
    }
    return NotificationType.sensorError;
  }
}

/// Represents a user-specific notification stored under `/notifications/{uid}/{id}`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.timestamp,
    required this.isRead,
  });

  final String id;
  final String title;
  final String description;
  final NotificationType type;
  final DateTime timestamp;
  final bool isRead;

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      title: (map['title']?.toString().trim().isNotEmpty ?? false)
          ? map['title'].toString()
          : 'Tank Alert',
      description: (map['description']?.toString().trim().isNotEmpty ?? false)
          ? map['description'].toString()
          : 'A tank monitoring event occurred.',
      type: NotificationType.fromCode(map['type']?.toString()),
      timestamp: SensorRules.parseTimestamp(map['timestamp']) ?? DateTime.now(),
      isRead: SensorRules.parseBool(map['isRead']) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'type': type.code,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'isRead': isRead,
    };
  }

  AppNotification copyWith({
    String? id,
    String? title,
    String? description,
    NotificationType? type,
    DateTime? timestamp,
    bool? isRead,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}

