import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import 'package:aquera/core/models/cash_payment_audit.dart';
import 'package:aquera/core/models/order.dart';

class AdminOrderService {
  final FirebaseFirestore _firestore;

  AdminOrderService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<Order>> watchOrders() {
    return _firestore
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => Order.fromMap(document.id, document.data()))
              .toList(growable: false),
        );
  }

  Future<CashPaymentAudit?> getCashPaymentAudit(String actionId) async {
    if (actionId.isEmpty) {
      throw const AdminOrderException('Payment audit reference is missing.');
    }
    final snapshot = await _firestore
        .collection('adminActions')
        .doc(actionId)
        .get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return CashPaymentAudit.fromMap(data);
  }

  Future<void> transitionStatus({
    required String orderId,
    required OrderStatus nextStatus,
    required String adminUid,
  }) async {
    if (adminUid.isEmpty) {
      throw const AdminOrderException('Admin sign-in required.');
    }
    final orderReference = _firestore.collection('orders').doc(orderId);
    final historyReference = orderReference.collection('statusHistory').doc();
    final actionReference = _firestore.collection('adminActions').doc();
    final reservationReference = _firestore
        .collection('deliverySlotReservations')
        .doc(orderId);

    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderReference);
      if (!orderSnapshot.exists || orderSnapshot.data() == null) {
        throw const AdminOrderException('Order not found.');
      }
      final order = Order.fromMap(orderId, orderSnapshot.data()!);
      final previousStatus = order.status;
      if (previousStatus == null || !order.canTransitionTo(nextStatus)) {
        throw const AdminOrderException(
          'That order status transition is invalid.',
        );
      }
      if (nextStatus == OrderStatus.cancelled &&
          order.paymentStatus == 'Paid') {
        throw const AdminOrderException(
          'Paid orders cannot be cancelled until the refund and audit workflow is available.',
        );
      }
      DocumentSnapshot<Map<String, dynamic>>? reservationSnapshot;
      DocumentReference<Map<String, dynamic>>? slotReference;
      DeliverySlotRelease? slotRelease;
      final releasesBeforeDispatch =
          nextStatus == OrderStatus.cancelled &&
          order.fulfillment == 'Delivery' &&
          previousStatus != OrderStatus.onDelivery;
      if (releasesBeforeDispatch) {
        reservationSnapshot = await transaction.get(reservationReference);
        final reservation = reservationSnapshot.data();
        if (reservationSnapshot.exists && reservation?['active'] == true) {
          final slotId = reservation?['slotId'];
          if (slotId is! String || slotId.isEmpty) {
            throw const AdminOrderException(
              'The delivery reservation is malformed.',
            );
          }
          slotReference = _firestore.collection('deliverySlots').doc(slotId);
          final slotSnapshot = await transaction.get(slotReference);
          if (!slotSnapshot.exists || slotSnapshot.data() == null) {
            throw const AdminOrderException(
              'The reserved delivery slot could not be found.',
            );
          }
          final bookedCount = slotSnapshot.data()!['bookedCount'];
          if (bookedCount is! int || bookedCount <= 0) {
            throw const AdminOrderException(
              'The delivery slot booking count is inconsistent.',
            );
          }
          slotRelease = DeliverySlotRelease(bookedCount);
        }
      }

      final statusHistoryId = historyReference.id;
      final adminActionId = actionReference.id;
      transaction.update(orderReference, {
        'orderStatus': nextStatus.label,
        'lastStatusHistoryId': statusHistoryId,
        'lastAdminActionId': adminActionId,
      });
      transaction.set(historyReference, {
        'fromStatus': order.orderStatus,
        'toStatus': nextStatus.label,
        'changedBy': adminUid,
        'changedAt': FieldValue.serverTimestamp(),
      });
      final action = <String, dynamic>{
        'actionType': 'orderStatus',
        'orderId': orderId,
        'adminUid': adminUid,
        'fromStatus': order.orderStatus,
        'toStatus': nextStatus.label,
        'createdAt': FieldValue.serverTimestamp(),
      };
      transaction.set(actionReference, action);
      if (slotRelease != null &&
          slotReference != null &&
          reservationSnapshot != null) {
        final reservationHistory = reservationReference
            .collection('history')
            .doc();
        transaction.update(slotReference, {
          'bookedCount': slotRelease.bookedCount - 1,
          'lastReleaseOrderId': orderId,
        });
        transaction.update(reservationReference, {
          'active': false,
          'releasedAt': FieldValue.serverTimestamp(),
          'releasedBy': adminUid,
          'lastHistoryId': reservationHistory.id,
        });
        transaction.set(reservationHistory, {
          'action': 'released',
          'changedBy': adminUid,
          'changedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> markCashPaymentPaid({
    required String orderId,
    required String adminUid,
  }) async {
    if (adminUid.isEmpty) {
      throw const AdminOrderException('Admin sign-in required.');
    }
    final orderReference = _firestore.collection('orders').doc(orderId);
    final actionReference = _firestore.collection('adminActions').doc();

    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderReference);
      if (!orderSnapshot.exists || orderSnapshot.data() == null) {
        throw const AdminOrderException('Order not found.');
      }
      final order = Order.fromMap(orderId, orderSnapshot.data()!);
      if (!order.canConfirmCash) {
        throw const AdminOrderException(
          'Cash can be confirmed only for an unpaid order at handover.',
        );
      }

      transaction.update(orderReference, {
        'paymentStatus': 'Paid',
        'paidAmount': order.total,
        'lastPaymentActionId': actionReference.id,
      });
      transaction.set(actionReference, {
        'actionType': 'cashPayment',
        'orderId': orderId,
        'adminUid': adminUid,
        'amount': order.total,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

class DeliverySlotRelease {
  final int bookedCount;

  const DeliverySlotRelease(this.bookedCount);
}

class AdminOrderException implements Exception {
  final String message;

  const AdminOrderException(this.message);

  @override
  String toString() => message;
}
