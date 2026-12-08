import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import 'package:aquera/app/validators.dart';
import 'package:aquera/core/models/cart_item.dart';
import 'package:aquera/core/models/delivery_slot.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/models/product.dart';

class OrderException implements Exception {
  final String message;

  const OrderException(this.message);

  @override
  String toString() => message;
}

class FirestoreOrderService {
  final FirebaseFirestore _firestore;
  FirestoreOrderService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<Order> createOrder({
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
    _validateRequest(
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

    final createdAt = DateTime.now();
    final normalizedRecipientPhone = Validators.normalizePhilippineMobile(
      recipientPhone,
    );
    if (Validators.fullName(recipientName) != null) {
      throw const OrderException('Enter a valid contact name.');
    }
    if (normalizedRecipientPhone == null) {
      throw const OrderException('Enter a valid recipient phone number.');
    }
    final trimmedSlotId = deliverySlotId.trim();
    final orderId =
        'AQ-${_dateStamp(createdAt)}-${_firestore.collection('orders').doc().id}';
    final orderReference = _firestore.collection('orders').doc(orderId);
    final reservationReference = _firestore
        .collection('deliverySlotReservations')
        .doc(orderId);
    final slotReference = fulfillment == 'Delivery'
        ? _firestore.collection('deliverySlots').doc(trimmedSlotId)
        : null;

    return _firestore.runTransaction<Order>((transaction) async {
      final itemSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final item in cartItems) {
        itemSnapshots.add(
          await transaction.get(
            _firestore.collection('products').doc(item.productId),
          ),
        );
      }

      final slotSnapshot = slotReference == null
          ? null
          : await transaction.get(slotReference);
      final orderItems = <OrderItem>[];
      final volumeByProductId = <String, int>{};
      for (var index = 0; index < cartItems.length; index++) {
        final snapshot = itemSnapshots[index];
        final data = snapshot.data();
        if (!snapshot.exists ||
            data == null ||
            data['available'] != true ||
            data['archived'] == true) {
          throw const OrderException(
            'A product in your cart is no longer available.',
          );
        }
        final name = data['name'];
        final price = data['price'];
        final size = data['size'];
        final configuredVolume = data['volumeMilliGallons'];
        final volume = size is String
            ? Product.volumeMilliGallonsForSize(size) ?? configuredVolume
            : null;
        if (data['type'] != 'purified' ||
            name is! String ||
            price is! num ||
            !price.isFinite ||
            price <= 0 ||
            size is! String ||
            volume is! int ||
            volume <= 0) {
          throw const OrderException(
            'A product in your cart is not a configured purified-water refill.',
          );
        }
        volumeByProductId[snapshot.id] = volume;
        final containerQuantity = newContainerCounts[snapshot.id]!;
        final configuredContainerPrice = data['containerPrice'];
        final containerUnitPrice = containerQuantity == 0
            ? 0.0
            : configuredContainerPrice is num &&
                  configuredContainerPrice.isFinite &&
                  configuredContainerPrice > 0
            ? configuredContainerPrice.toDouble()
            : throw OrderException(
                'The new ${Product.containerLabels[size] ?? size} container price is not configured.',
              );
        orderItems.add(
          OrderItem(
            productId: snapshot.id,
            name: name,
            size: size,
            unitPrice: price.toDouble(),
            quantity: cartItems[index].quantity,
            containerQuantity: containerQuantity,
            containerUnitPrice: containerUnitPrice,
          ),
        );
      }

      final subtotal = orderItems.fold<double>(
        0,
        (currentSubtotal, item) => currentSubtotal + item.subtotal,
      );
      final isDelivery = fulfillment == 'Delivery';
      final volumeMilliGallons = orderItems.fold<int>(
        0,
        (total, item) =>
            total + volumeByProductId[item.productId]! * item.quantity,
      );
      final fee = Order.calculateDeliveryFee(
        isDelivery: isDelivery,
        volumeMilliGallons: volumeMilliGallons,
      );
      final slot = slotSnapshot == null || !slotSnapshot.exists
          ? null
          : DeliverySlot.fromMap(slotSnapshot.id, slotSnapshot.data()!);
      if (isDelivery &&
          (slot == null ||
              !slot.isOpen ||
              !slot.startsAt.isAfter(DateTime.now()) ||
              slot.availableCount <= 0)) {
        throw const OrderException(
          'That delivery slot is closed, full, or no longer available.',
        );
      }

      final order = Order(
        id: orderId,
        userId: userId,
        items: orderItems,
        fulfillment: fulfillment,
        deliveryAddress: isDelivery ? deliveryAddress.trim() : '',
        recipientName: recipientName.trim(),
        recipientPhone: normalizedRecipientPhone,
        deliverySlotId: isDelivery ? trimmedSlotId : '',
        fee: fee,
        total: subtotal + fee,
        paymentMethod: paymentMethod,
        createdAt: createdAt,
      );

      transaction.set(orderReference, order.toMap());
      if (isDelivery && slotSnapshot != null && slot != null) {
        transaction.update(slotReference!, {
          'bookedCount': slot.bookedCount + 1,
          'lastReservationOrderId': orderId,
        });
        transaction.set(reservationReference, {
          'orderId': orderId,
          'slotId': trimmedSlotId,
          'userId': userId,
          'active': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return order;
    });
  }

  Stream<List<Order>> watchUserOrders(String userId) {
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((document) => Order.fromMap(document.id, document.data()))
              .toList();
          orders.sort(
            (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
                ),
          );
          return orders;
        });
  }

  Stream<Order?> watchOrder(String orderId) {
    return _firestore
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map(
          (document) => document.data() == null
              ? null
              : Order.fromMap(document.id, document.data()!),
        );
  }

  Stream<List<OrderStatusHistory>> watchStatusHistory(String orderId) {
    return _firestore
        .collection('orders')
        .doc(orderId)
        .collection('statusHistory')
        .orderBy('changedAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) =>
                    OrderStatusHistory.fromMap(document.id, document.data()),
              )
              .toList(growable: false),
        );
  }

  void _validateRequest({
    required String userId,
    required List<CartItem> cartItems,
    required Map<String, int> newContainerCounts,
    required String fulfillment,
    required String paymentMethod,
    required String deliveryAddress,
    required String recipientName,
    required String recipientPhone,
    required String deliverySlotId,
  }) {
    if (userId.trim().isEmpty) {
      throw const OrderException('You must be signed in to place an order.');
    }
    if (cartItems.isEmpty) throw const OrderException('Your cart is empty.');
    if (cartItems.length > Order.maxDistinctProducts) {
      throw const OrderException('Maximum of 3 different products per order.');
    }
    final productIds = cartItems.map((item) => item.productId).toSet();
    if (productIds.length != cartItems.length ||
        cartItems.any((item) => item.productId.isEmpty || item.quantity <= 0)) {
      throw const OrderException('Cart contains invalid items.');
    }
    if (newContainerCounts.length != cartItems.length ||
        cartItems.any((item) {
          final count = newContainerCounts[item.productId];
          return count == null || count < 0 || count > item.quantity;
        })) {
      throw const OrderException(
        'Choose how many new containers are needed for each refill.',
      );
    }
    if (fulfillment != 'Pickup' && fulfillment != 'Delivery') {
      throw const OrderException('Choose pickup or delivery.');
    }
    final permittedPaymentMethods = fulfillment == 'Delivery'
        ? {Order.cashOnDelivery}
        : {Order.cashOnPickup};
    if (!permittedPaymentMethods.contains(paymentMethod)) {
      throw const OrderException('Choose a valid payment method.');
    }
    if (fulfillment == 'Delivery' &&
        (deliveryAddress.trim().isEmpty || deliverySlotId.trim().isEmpty)) {
      throw const OrderException(
        'Enter the delivery address, recipient details, and a delivery slot.',
      );
    }
    if (fulfillment == 'Pickup' && deliverySlotId.isNotEmpty) {
      throw const OrderException(
        'Pickup orders cannot reserve a delivery slot.',
      );
    }
  }

  String _dateStamp(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}${two(date.month)}${two(date.day)}';
  }
}
