import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import 'package:aquera/core/models/cash_payment_audit.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/services/admin_order_service.dart';
import 'package:aquera/core/services/users_service.dart';

class AdminOrderProvider extends ChangeNotifier {
  final AdminOrderService _service;
  final UsersGateway _usersService;

  bool _busy = false;
  String? _error;

  AdminOrderProvider({AdminOrderService? service, UsersGateway? usersService})
    : _service = service ?? AdminOrderService(),
      _usersService = usersService ?? UsersService();

  bool get busy => _busy;
  String? get error => _error;

  Stream<List<Order>> watchOrders() => _service.watchOrders();

  Future<CashPaymentAudit?> getCashPaymentAudit(String actionId) =>
      _service.getCashPaymentAudit(actionId);

  Future<AppUser?> getCustomerProfile(String userId) =>
      _usersService.getProfile(userId);

  Future<bool> transitionStatus({
    required String orderId,
    required OrderStatus nextStatus,
    required String adminUid,
  }) => _run(
    () => _service.transitionStatus(
      orderId: orderId,
      nextStatus: nextStatus,
      adminUid: adminUid,
    ),
  );

  Future<bool> markCashPaymentPaid({
    required String orderId,
    required String adminUid,
  }) => _run(
    () => _service.markCashPaymentPaid(orderId: orderId, adminUid: adminUid),
  );

  Future<bool> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AdminOrderException catch (error) {
      _error = error.message;
      return false;
    } on FirebaseException catch (error) {
      _error = error.message ?? 'The admin action could not be completed.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
