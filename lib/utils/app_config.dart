/// Centralized configuration constants, thresholds, and Firebase RTDB paths
/// for the AquaPulse application.
class AppConfig {
  AppConfig._();

  // Application metadata
  static const String appName = 'AquaPulse';
  static const String appVersion = '1.0.0';
  static const String buildNumber = '1';

  // Temperature thresholds (in degrees Celsius)
  // Exactly 20°C and 35°C are considered NORMAL.
  static const double minNormalTemperatureCelsius = 20.0;
  static const double maxNormalTemperatureCelsius = 35.0;

  // Connectivity and freshness timeouts
  static const Duration heartbeatTimeout = Duration(seconds: 30);
  static const Duration staleDataTimeout = Duration(seconds: 60);
  static const Duration connectivityCheckInterval = Duration(seconds: 5);
  static const Duration connectionCheckTimeout = Duration(seconds: 10);
  static const Duration databaseRequestTimeout = Duration(seconds: 15);

  // Firebase Realtime Database root paths
  static const String currentPath = 'current';
  static const String devicePath = 'device';
  static const String historyPath = 'history';
  static const String notificationsPath = 'notifications';
  static const String usersPath = 'users';

  static String userProfilePath(String uid) => '$usersPath/$uid';
  static String userNotificationsPath(String uid) => '$notificationsPath/$uid';
  static String userNotificationItemPath(String uid, String id) =>
      '$notificationsPath/$uid/$id';

  // Notification type identifiers stored in Firebase
  static const String notificationTypeLowWater = 'LOW_WATER';
  static const String notificationTypeNearlyFull = 'NEARLY_FULL';
  static const String notificationTypeTemperatureWarning =
      'TEMPERATURE_WARNING';
  static const String notificationTypeSensorError = 'SENSOR_ERROR';
  static const String notificationTypeDeviceOffline = 'DEVICE_OFFLINE';

  // Android Local Notification channel configuration
  static const String alertChannelId = 'aquapulse_alerts_channel';
  static const String alertChannelName = 'AquaPulse Tank Alerts';
  static const String alertChannelDescription =
      'Real-time alerts for water levels, temperature warnings, sensor errors, and device connectivity.';

  // Pagination & query limits
  static const int historyPageSize = 20;
  static const int chartHistoryLimit = 24;
  static const int recentActivityLimit = 5;

  // Password policy
  static const int minPasswordLength = 8;
}
