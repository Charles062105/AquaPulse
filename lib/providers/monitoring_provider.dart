import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../models/device_status.dart';
import '../models/history_record.dart';
import '../models/sensor_reading.dart';
import '../services/database_service.dart';
import '../utils/app_config.dart';
import '../utils/error_mapper.dart';
import '../utils/sensor_rules.dart';
import 'notification_provider.dart';

/// Represents a lightweight recent monitoring event displayed on the dashboard.
class MonitoringActivityItem {
  const MonitoringActivityItem({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.isAlert,
  });

  final String title;
  final String subtitle;
  final DateTime timestamp;
  final bool isAlert;
}

/// Manages real-time monitoring streams for `/current`, `/device`, and recent `/history`.
///
/// Tracks condition baselines so notifications only fire when a monitored
/// condition transitions, preventing duplicates on repeated listener events
/// or application restarts.
class MonitoringProvider extends ChangeNotifier {
  MonitoringProvider({required this._databaseService});

  final DatabaseService _databaseService;

  StreamSubscription<SensorReading?>? _currentSubscription;
  StreamSubscription<DeviceStatus?>? _deviceSubscription;
  StreamSubscription<bool>? _firebaseConnectionSubscription;
  StreamSubscription<List<HistoryRecord>>? _recentHistorySubscription;
  Timer? _heartbeatTimer;

  String? _uid;
  NotificationProvider? _notificationProvider;

  SensorReading? _currentReading;
  DeviceStatus? _deviceStatus;
  List<HistoryRecord> _recentHistory = const [];
  final List<MonitoringActivityItem> _sessionEvents = [];

  bool _isCurrentLoading = false;
  bool _isDeviceLoading = false;
  bool _isHistoryLoading = false;
  bool _hasEvaluatedDeviceOnce = false;
  bool _hasRequestedConnectionCheck = false;
  bool _isCheckingConnection = false;
  bool? _firebaseConnected;
  Future<void>? _connectionAttempt;
  int _connectionGeneration = 0;
  bool _isDisposed = false;

  String? _currentError;
  String? _deviceError;
  String? _historyError;
  String? _connectionError;

  // Baseline condition tracking for transition-only notifications
  bool _hasWaterBaseline = false;
  bool _hasTempBaseline = false;
  bool _hasDeviceBaseline = false;
  WaterLevelCategory? _previousWaterCategory;
  TemperatureCategory? _previousTempCategory;
  DeviceConnectionState? _previousDeviceState;

  SensorReading? get currentReading => _currentReading;
  DeviceStatus? get deviceStatus => _deviceStatus;
  List<HistoryRecord> get recentHistory => _recentHistory;
  List<MonitoringActivityItem> get sessionEvents =>
      List.unmodifiable(_sessionEvents);

  bool get isLoading => _isCurrentLoading || _isDeviceLoading;
  bool get isCurrentLoading => _isCurrentLoading;
  bool get isDeviceLoading => _isDeviceLoading;
  bool get isHistoryLoading => _isHistoryLoading;

  String? get currentError => _currentError;
  String? get deviceError => _deviceError;
  String? get historyError => _historyError;
  String? get combinedError => _currentError ?? _deviceError;
  bool get isCheckingConnection => _isCheckingConnection;

  ConnectionCheckState get connectionCheckState {
    if (_isCheckingConnection) return ConnectionCheckState.connecting;
    if (!_hasRequestedConnectionCheck) {
      return ConnectionCheckState.disconnected;
    }
    if (_firebaseConnected != true ||
        _connectionError != null ||
        _deviceError != null) {
      return ConnectionCheckState.connectionFailed;
    }
    return _deviceStatus?.isOnline() == true
        ? ConnectionCheckState.connected
        : ConnectionCheckState.deviceOffline;
  }

  String get connectionMessage {
    switch (connectionCheckState) {
      case ConnectionCheckState.disconnected:
        return 'Device has not been checked yet. Tap Connect Device to check Firebase and the ESP32.';
      case ConnectionCheckState.connecting:
        return 'Connecting to Firebase and checking the ESP32 heartbeat...';
      case ConnectionCheckState.connected:
        return 'Firebase is reachable and the ESP32 status and heartbeat are current.';
      case ConnectionCheckState.connectionFailed:
        return _connectionError ??
            _deviceError ??
            'Unable to reach Firebase. Check your internet connection and try again.';
      case ConnectionCheckState.deviceOffline:
        return 'Firebase is reachable, but the ESP32 is offline or its heartbeat is missing or stale.';
    }
  }

  DeviceConnectionState get connectionState {
    if (_deviceStatus == null) {
      return _hasEvaluatedDeviceOnce
          ? DeviceConnectionState.offline
          : DeviceConnectionState.connecting;
    }
    return _deviceStatus!.evaluateConnectionState(
      hasEvaluatedOnce: _hasEvaluatedDeviceOnce,
    );
  }

  bool get isSensorDataStale =>
      _currentReading == null ? false : _currentReading!.isStale();

  /// Connects or disconnects Firebase listeners when authentication state changes.
  void updateDependencies({
    required String? uid,
    required NotificationProvider notificationProvider,
  }) {
    _notificationProvider = notificationProvider;

    if (_uid == uid) return;
    _uid = uid;

    _cancelAllSubscriptions();
    _resetState();

    if (uid != null) {
      Future.microtask(() {
        if (_uid == uid) {
          _startMonitoring();
        }
      });
    } else {
      Future.microtask(() {
        if (_uid == null) {
          notifyListeners();
        }
      });
    }
  }

  void _resetState() {
    _connectionGeneration++;
    _currentReading = null;
    _deviceStatus = null;
    _recentHistory = const [];
    _sessionEvents.clear();
    _isCurrentLoading = false;
    _isDeviceLoading = false;
    _isHistoryLoading = false;
    _hasEvaluatedDeviceOnce = false;
    _hasRequestedConnectionCheck = false;
    _isCheckingConnection = false;
    _firebaseConnected = null;
    _connectionAttempt = null;
    _currentError = null;
    _deviceError = null;
    _historyError = null;
    _connectionError = null;
    _hasWaterBaseline = false;
    _hasTempBaseline = false;
    _hasDeviceBaseline = false;
    _previousWaterCategory = null;
    _previousTempCategory = null;
    _previousDeviceState = null;
  }

  void _startMonitoring() {
    _isCurrentLoading = true;
    _isDeviceLoading = true;
    _isHistoryLoading = true;
    _currentError = null;
    _deviceError = null;
    _historyError = null;
    notifyListeners();

    _currentSubscription = _databaseService.watchCurrentSensor().listen(
      (reading) {
        _currentReading = reading;
        _isCurrentLoading = false;
        _currentError = null;
        if (reading != null) {
          _evaluateSensorTransitions(reading);
        }
        notifyListeners();
      },
      onError: (Object error) {
        _isCurrentLoading = false;
        _currentError = ErrorMapper.mapDatabaseError(error);
        notifyListeners();
      },
    );

    _firebaseConnectionSubscription = _databaseService
        .watchFirebaseConnectivity()
        .listen(
          (isConnected) {
            _firebaseConnected = isConnected;
            if (isConnected) {
              _connectionError = null;
            }
            notifyListeners();
          },
          onError: (Object error) {
            _connectionError = ErrorMapper.mapDatabaseError(error);
            notifyListeners();
          },
        );

    _deviceSubscription = _databaseService.watchDeviceStatus().listen(
      (status) {
        _deviceStatus = status;
        _isDeviceLoading = false;
        _hasEvaluatedDeviceOnce = true;
        _deviceError = null;
        _connectionError = null;
        _evaluateDeviceTransition();
        notifyListeners();
      },
      onError: (Object error) {
        _isDeviceLoading = false;
        _hasEvaluatedDeviceOnce = true;
        _deviceError = ErrorMapper.mapDatabaseError(error);
        notifyListeners();
      },
    );

    _recentHistorySubscription = _databaseService
        .watchRecentHistory(limit: AppConfig.chartHistoryLimit)
        .listen(
          (records) {
            _recentHistory = records;
            _isHistoryLoading = false;
            _historyError = null;
            notifyListeners();
          },
          onError: (Object error) {
            _isHistoryLoading = false;
            _historyError = ErrorMapper.mapDatabaseError(error);
            notifyListeners();
          },
        );

    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(AppConfig.connectivityCheckInterval, (_) {
      if (!_hasEvaluatedDeviceOnce) return;
      _evaluateDeviceTransition();
      notifyListeners();
    });
  }

  /// Checks RTDB reachability, then verifies the ESP32 status and fresh heartbeat.
  ///
  /// Simultaneous taps share one in-flight check; a later tap retries it.
  Future<void> connectDevice() {
    final runningAttempt = _connectionAttempt;
    if (runningAttempt != null) return runningAttempt;

    _hasRequestedConnectionCheck = true;
    _isCheckingConnection = true;
    _connectionError = null;
    notifyListeners();

    final generation = _connectionGeneration;
    final attempt = _runConnectionCheck(generation);
    _connectionAttempt = attempt;
    return attempt;
  }

  Future<void> _runConnectionCheck(int generation) async {
    try {
      final isReachable = await _databaseService.checkFirebaseConnectivity();
      if (generation != _connectionGeneration || _isDisposed) return;
      _firebaseConnected = isReachable;
      if (!isReachable) return;

      final status = await _databaseService.fetchDeviceStatusOnce();
      if (generation != _connectionGeneration || _isDisposed) return;
      final reading = await _databaseService.fetchCurrentSensorOnce();
      if (generation != _connectionGeneration || _isDisposed) return;
      _deviceStatus = status;
      _currentReading = reading;
      _hasEvaluatedDeviceOnce = true;
      _isDeviceLoading = false;
      _isCurrentLoading = false;
      _deviceError = null;
      _currentError = null;
      if (reading != null) {
        _evaluateSensorTransitions(reading);
      }
      _evaluateDeviceTransition();
    } catch (error) {
      if (generation == _connectionGeneration && !_isDisposed) {
        _connectionError = ErrorMapper.mapDatabaseError(error);
      }
    } finally {
      if (generation == _connectionGeneration && !_isDisposed) {
        _isCheckingConnection = false;
        _connectionAttempt = null;
        notifyListeners();
      }
    }
  }

  void refreshMonitoring() {
    if (_uid == null) return;
    _cancelAllSubscriptions();
    _resetState();
    _startMonitoring();
  }

  void _evaluateSensorTransitions(SensorReading reading) {
    final waterCategory = reading.waterLevelCategory;
    if (!_hasWaterBaseline) {
      _hasWaterBaseline = true;
      _previousWaterCategory = waterCategory;
    } else if (_previousWaterCategory != waterCategory) {
      _previousWaterCategory = waterCategory;
      _recordSessionEvent(
        title: 'Water Level: ${waterCategory.label}',
        subtitle: waterCategory.description,
        isAlert:
            waterCategory == WaterLevelCategory.low ||
            waterCategory == WaterLevelCategory.nearlyFull ||
            waterCategory == WaterLevelCategory.sensorError,
      );

      switch (waterCategory) {
        case WaterLevelCategory.low:
          _notificationProvider?.notifyConditionChange(
            type: NotificationType.lowWater,
            title: 'Low Water Alert',
            description:
                'Tank water level is LOW (all three float switches are OFF).',
          );
          break;
        case WaterLevelCategory.nearlyFull:
          _notificationProvider?.notifyConditionChange(
            type: NotificationType.nearlyFull,
            title: 'Tank Nearly Full',
            description:
                'Tank water level is NEARLY FULL (all float switches are ON).',
          );
          break;
        case WaterLevelCategory.sensorError:
          _notificationProvider?.notifyConditionChange(
            type: NotificationType.sensorError,
            title: 'Float Switch Sensor Error',
            description:
                'Invalid or missing float-switch state combination detected.',
          );
          break;
        case WaterLevelCategory.lowModerate:
        case WaterLevelCategory.normal:
          break;
      }
    }

    final tempCategory = reading.temperatureCategory;
    if (!_hasTempBaseline) {
      _hasTempBaseline = true;
      _previousTempCategory = tempCategory;
    } else if (_previousTempCategory != tempCategory) {
      _previousTempCategory = tempCategory;
      final tempText = reading.temperature != null
          ? '${reading.temperature!.toStringAsFixed(1)}°C'
          : 'Unavailable';

      _recordSessionEvent(
        title: 'Temperature: ${tempCategory.label}',
        subtitle: 'Measured temperature: $tempText',
        isAlert: tempCategory != TemperatureCategory.normal,
      );

      switch (tempCategory) {
        case TemperatureCategory.tooHot:
          _notificationProvider?.notifyConditionChange(
            type: NotificationType.temperatureWarning,
            title: 'High Temperature Warning',
            description:
                'Water temperature reached $tempText (above ${AppConfig.maxNormalTemperatureCelsius.toStringAsFixed(0)}°C).',
          );
          break;
        case TemperatureCategory.tooCold:
          _notificationProvider?.notifyConditionChange(
            type: NotificationType.temperatureWarning,
            title: 'Low Temperature Warning',
            description:
                'Water temperature dropped to $tempText (below ${AppConfig.minNormalTemperatureCelsius.toStringAsFixed(0)}°C).',
          );
          break;
        case TemperatureCategory.sensorUnavailable:
          _notificationProvider?.notifyConditionChange(
            type: NotificationType.sensorError,
            title: 'Temperature Sensor Unavailable',
            description: 'DS18B20 temperature reading is missing or invalid.',
          );
          break;
        case TemperatureCategory.normal:
          break;
      }
    }
  }

  void _evaluateDeviceTransition() {
    final currentState = connectionState;
    if (currentState == DeviceConnectionState.connecting) return;

    if (!_hasDeviceBaseline) {
      _hasDeviceBaseline = true;
      _previousDeviceState = currentState;
      return;
    }

    if (_previousDeviceState != currentState) {
      _previousDeviceState = currentState;
      _recordSessionEvent(
        title: 'Device ${currentState.label}',
        subtitle: currentState == DeviceConnectionState.offline
            ? 'ESP32 heartbeat exceeded ${AppConfig.heartbeatTimeout.inSeconds}s timeout.'
            : 'ESP32 heartbeat restored.',
        isAlert: currentState == DeviceConnectionState.offline,
      );

      if (currentState == DeviceConnectionState.offline) {
        _notificationProvider?.notifyConditionChange(
          type: NotificationType.deviceOffline,
          title: 'ESP32 Device Offline',
          description:
              'No heartbeat received within ${AppConfig.heartbeatTimeout.inSeconds} seconds.',
        );
      }
    }
  }

  void _recordSessionEvent({
    required String title,
    required String subtitle,
    required bool isAlert,
  }) {
    _sessionEvents.insert(
      0,
      MonitoringActivityItem(
        title: title,
        subtitle: subtitle,
        timestamp: DateTime.now(),
        isAlert: isAlert,
      ),
    );
    if (_sessionEvents.length > 20) {
      _sessionEvents.removeLast();
    }
  }

  void _cancelAllSubscriptions() {
    _currentSubscription?.cancel();
    _currentSubscription = null;
    _deviceSubscription?.cancel();
    _deviceSubscription = null;
    _firebaseConnectionSubscription?.cancel();
    _firebaseConnectionSubscription = null;
    _recentHistorySubscription?.cancel();
    _recentHistorySubscription = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _connectionGeneration++;
    _cancelAllSubscriptions();
    super.dispose();
  }
}
