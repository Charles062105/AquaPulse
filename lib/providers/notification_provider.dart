import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../models/user_profile.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../utils/error_mapper.dart';

/// Manages user-specific notifications in `/notifications/{uid}` and local alerts.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({
    required this._databaseService,
    required this._notificationService,
  });

  final DatabaseService _databaseService;
  final NotificationService _notificationService;

  StreamSubscription<List<AppNotification>>? _subscription;

  String? _uid;
  NotificationPreferences _preferences = const NotificationPreferences();
  List<AppNotification> _notifications = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  /// Syncs auth UID and notification preferences when [AuthProvider] updates.
  void updateAuthContext({
    required String? uid,
    required NotificationPreferences preferences,
  }) {
    _preferences = preferences;

    if (_uid == uid) {
      return;
    }

    _uid = uid;
    _subscription?.cancel();
    _subscription = null;
    _notifications = const [];
    _isLoading = false;
    _errorMessage = null;

    if (uid == null) {
      Future.microtask(() {
        if (_uid == null) notifyListeners();
      });
      return;
    }

    Future.microtask(() {
      if (_uid == uid) {
        _subscribe(uid);
      }
    });
  }

  void _subscribe(String uid) {
    _subscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _databaseService
        .watchNotifications(uid)
        .listen(
          (items) {
            _notifications = items;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (Object error) {
            _isLoading = false;
            _errorMessage = ErrorMapper.mapDatabaseError(error);
            notifyListeners();
          },
        );
  }

  void refresh() {
    final uid = _uid;
    if (uid != null) {
      _subscribe(uid);
    }
  }

  /// Creates a Firebase notification record and triggers a local Android alert
  /// only when the user's preferences permit this [type].
  Future<void> notifyConditionChange({
    required NotificationType type,
    required String title,
    required String description,
  }) async {
    final uid = _uid;
    if (uid == null) return;
    if (!_preferences.isTypeEnabled(type)) return;

    try {
      await _databaseService.createNotification(
        uid: uid,
        title: title,
        description: description,
        type: type,
      );
      await _notificationService.showLocalAlertNotification(
        title: title,
        body: description,
        payload: type.code,
      );
    } catch (e) {
      debugPrint('Failed to persist/show notification: $e');
    }
  }

  Future<bool> markAsRead(String notificationId) async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      await _databaseService.markNotificationRead(
        uid: uid,
        notificationId: notificationId,
      );
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapDatabaseError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> markAllAsRead() async {
    final uid = _uid;
    if (uid == null) return false;

    final unreadIds = _notifications
        .where((n) => !n.isRead)
        .map((n) => n.id)
        .toList();
    if (unreadIds.isEmpty) return true;

    try {
      await _databaseService.markAllNotificationsRead(
        uid: uid,
        notificationIds: unreadIds,
      );
      return true;
    } catch (e) {
      _errorMessage = ErrorMapper.mapDatabaseError(e);
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
