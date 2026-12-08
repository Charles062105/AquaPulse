import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:aquera/core/models/cart_item.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/services/firestore_order_service.dart';

class OrderProvider extends ChangeNotifier {
  final FirestoreOrderService _service;

  bool _submitting = false;
  String? _error;

  OrderProvider({FirestoreOrderService? service})
    : _service = service ?? FirestoreOrderService();

  bool get submitting => _submitting;
  String? get error => _error;

  Future<Order?> createOrder({
    required String userId,
    required List<CartItem> cartItems,
    required Map<String, int> newContainerCounts,
    required String fulfillment,
    required String paymentMethod,
    String deliveryAddress = '',
    String recipientName = '',
    String recipientPhone = '',
    String deliverySlotId = '',
  }) async {
    if (_submitting) return null;
    _submitting = true;
    _error = null;
    notifyListeners();
    try {
      return await _service.createOrder(
        userId: userId,
        cartItems: cartItems,
        newContainerCounts: newContainerCounts,
        fulfillment: fulfillment,
        paymentMethod: paymentMethod,
        deliveryAddress: deliveryAddress,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        deliverySlotId: deliverySlotId,
      );
    } on OrderException catch (error) {
      _error = error.message;
      return null;
    } on FirebaseException catch (error) {
      _error = _readableError(error);
      return null;
    } on FormatException catch (error) {
      _error = error.message;
      return null;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  String _readableError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Firestore authorization failed: ${error.message?.trim().isNotEmpty == true ? error.message!.trim() : 'Missing or insufficient permissions.'}';
      case 'unavailable':
        return 'The store is temporarily unavailable. Check your connection and try again.';
      case 'failed-precondition':
        return 'The delivery slot or product availability changed. Please review your order and try again.';
      default:
        return error.message ?? 'Could not place the order. Try again.';
    }
  }

  Stream<List<Order>> watchUserOrders(String userId) =>
      _service.watchUserOrders(userId);

  Stream<Order?> watchOrder(String orderId) => _service.watchOrder(orderId);

  Stream<List<OrderStatusHistory>> watchStatusHistory(String orderId) =>
      _service.watchStatusHistory(orderId);
}
