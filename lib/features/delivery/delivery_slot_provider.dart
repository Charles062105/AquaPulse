import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:aquera/core/models/delivery_slot.dart';
import 'package:aquera/core/services/delivery_slot_service.dart';

class DeliverySlotProvider extends ChangeNotifier {
  final DeliverySlotService _service;
  StreamSubscription<List<DeliverySlot>>? _subscription;
  int _subscriptionVersion = 0;

  List<DeliverySlot> _slots = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _boundUserId;

  DeliverySlotProvider({DeliverySlotService? service})
    : _service = service ?? DeliverySlotService() {
    _listen();
  }

  void _listen() {
    final version = ++_subscriptionVersion;
    unawaited(_subscription?.cancel());
    _subscription = _service.watchSlots().listen(
      (slots) {
        if (version != _subscriptionVersion) return;
        _slots = slots;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (version != _subscriptionVersion) return;
        _loading = false;
        _error = error is FirebaseException
            ? error.message ?? 'Unable to load delivery schedules.'
            : 'Unable to load delivery schedules.';
        notifyListeners();
      },
    );
  }

  void reload() {
    _loading = true;
    _error = null;
    notifyListeners();
    _listen();
  }

  void bindToUser(String? userId) {
    if (_boundUserId == userId) return;
    _boundUserId = userId;
    reload();
  }

  List<DeliverySlot> get slots => List.unmodifiable(_slots);
  List<DeliverySlot> get availableSlots =>
      _slots.where((slot) => slot.isAvailable).toList(growable: false);
  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;

  Future<bool> saveSlot(DeliverySlot slot) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.saveSlot(slot);
      return true;
    } on FirebaseException catch (error) {
      _error = _readableError(error);
      return false;
    } on ArgumentError catch (error) {
      _error = error.message?.toString() ?? 'The delivery slot is invalid.';
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  String _readableError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Delivery schedule changes require administrator permissions and a valid future slot.';
      case 'unavailable':
        return 'Network problem. Check your connection and try again.';
      default:
        return error.message ?? 'Unable to save the delivery slot.';
    }
  }

  @override
  void dispose() {
    _subscriptionVersion++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
