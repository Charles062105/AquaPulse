import '../utils/sensor_rules.dart';
import 'app_notification.dart';

/// User-configurable alert preferences persisted under `/users/{uid}/notificationPreferences`.
class NotificationPreferences {
  const NotificationPreferences({
    this.lowWater = true,
    this.nearlyFull = true,
    this.temperatureWarning = true,
    this.sensorError = true,
    this.deviceOffline = true,
  });

  final bool lowWater;
  final bool nearlyFull;
  final bool temperatureWarning;
  final bool sensorError;
  final bool deviceOffline;

  factory NotificationPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const NotificationPreferences();
    return NotificationPreferences(
      lowWater: SensorRules.parseBool(map['lowWater']) ?? true,
      nearlyFull: SensorRules.parseBool(map['nearlyFull']) ?? true,
      temperatureWarning:
          SensorRules.parseBool(map['temperatureWarning']) ?? true,
      sensorError: SensorRules.parseBool(map['sensorError']) ?? true,
      deviceOffline: SensorRules.parseBool(map['deviceOffline']) ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'lowWater': lowWater,
      'nearlyFull': nearlyFull,
      'temperatureWarning': temperatureWarning,
      'sensorError': sensorError,
      'deviceOffline': deviceOffline,
    };
  }

  bool isTypeEnabled(NotificationType type) {
    switch (type) {
      case NotificationType.lowWater:
        return lowWater;
      case NotificationType.nearlyFull:
        return nearlyFull;
      case NotificationType.temperatureWarning:
        return temperatureWarning;
      case NotificationType.sensorError:
        return sensorError;
      case NotificationType.deviceOffline:
        return deviceOffline;
    }
  }

  NotificationPreferences copyWith({
    bool? lowWater,
    bool? nearlyFull,
    bool? temperatureWarning,
    bool? sensorError,
    bool? deviceOffline,
  }) {
    return NotificationPreferences(
      lowWater: lowWater ?? this.lowWater,
      nearlyFull: nearlyFull ?? this.nearlyFull,
      temperatureWarning: temperatureWarning ?? this.temperatureWarning,
      sensorError: sensorError ?? this.sensorError,
      deviceOffline: deviceOffline ?? this.deviceOffline,
    );
  }
}

/// Authenticated user profile stored under `/users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.notificationPreferences,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final NotificationPreferences notificationPreferences;

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isEmpty ? email : combined;
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    return UserProfile(
      uid: uid,
      firstName: map['firstName']?.toString().trim() ?? '',
      lastName: map['lastName']?.toString().trim() ?? '',
      email: map['email']?.toString().trim() ?? '',
      notificationPreferences: NotificationPreferences.fromMap(
        SensorRules.asStringMap(map['notificationPreferences']),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'notificationPreferences': notificationPreferences.toMap(),
    };
  }

  UserProfile copyWith({
    String? uid,
    String? firstName,
    String? lastName,
    String? email,
    NotificationPreferences? notificationPreferences,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
    );
  }
}

