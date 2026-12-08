import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/core/models/product.dart';

enum OrderStatus {
  pending('Pending'),
  confirmed('Confirmed'),
  preparing('Preparing'),
  readyForPickup('Ready for Pickup'),
  onDelivery('On Delivery'),
  delivered('Delivered'),
  cancelled('Cancelled');

  const OrderStatus(this.label);

  final String label;

  static OrderStatus? fromLabel(String label) {
    final normalized = label.trim();
    if (normalized == 'Out for Delivery') return onDelivery;
    for (final status in values) {
      if (status.label == normalized) return status;
    }
    return null;
  }

  static String normalizeLabel(String label) =>
      fromLabel(label)?.label ?? label.trim();
}

class OrderItem {
  final String productId;
  final String name;
  final String size;
  final double unitPrice;
  final int quantity;
  final int containerQuantity;
  final double containerUnitPrice;
  double get containerSubtotal => containerQuantity * containerUnitPrice;
  final double subtotal;
  String get sizeLabel => size.isEmpty
      ? 'Size not recorded'
      : Product.waterSizeLabels[size] ?? size;
  String get containerLabel =>
      size.isEmpty ? 'container' : Product.containerLabels[size] ?? size;

  const OrderItem({
    required this.productId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    this.size = '',
    this.containerQuantity = 0,
    this.containerUnitPrice = 0,
    double? subtotal,
  }) : subtotal =
           subtotal ??
           unitPrice * quantity + containerQuantity * containerUnitPrice;

  factory OrderItem.fromMap(Map<String, dynamic> data) {
    final productId = data['productId'];
    final name = data['name'];
    final size = data['size'];
    final unitPrice = data['unitPrice'];
    final quantity = data['quantity'];
    final containerQuantity = data['containerQuantity'];
    final containerUnitPrice = data['containerUnitPrice'];
    final subtotal = data['subtotal'];
    if (productId is! String ||
        name is! String ||
        (size != null && size is! String) ||
        unitPrice is! num ||
        !unitPrice.isFinite ||
        unitPrice <= 0 ||
        quantity is! int ||
        quantity <= 0 ||
        (containerQuantity != null && containerQuantity is! int) ||
        (containerQuantity != null &&
            (containerQuantity < 0 || containerQuantity > quantity)) ||
        (containerUnitPrice != null && containerUnitPrice is! num) ||
        (containerUnitPrice != null &&
            (!containerUnitPrice.isFinite || containerUnitPrice < 0)) ||
        (subtotal != null && subtotal is! num)) {
      throw const FormatException('Order item data is malformed.');
    }
    if (subtotal is num && (!subtotal.isFinite || subtotal < 0)) {
      throw const FormatException('Order item data is malformed.');
    }
    if ((containerQuantity ?? 0) > 0 &&
        (containerUnitPrice == null || containerUnitPrice <= 0)) {
      throw const FormatException('Order item data is malformed.');
    }
    return OrderItem(
      productId: productId,
      name: name,
      size: size ?? '',
      unitPrice: unitPrice.toDouble(),
      quantity: quantity,
      containerQuantity: containerQuantity ?? 0,
      containerUnitPrice: (containerUnitPrice as num?)?.toDouble() ?? 0,
      subtotal: (subtotal as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'name': name,
    'size': size,
    'unitPrice': unitPrice,
    'quantity': quantity,
    'containerQuantity': containerQuantity,
    'containerUnitPrice': containerUnitPrice,
    'containerSubtotal': containerSubtotal,
    'subtotal': subtotal,
  };
}

class OrderStatusHistory {
  final String id;
  final String fromStatus;
  final String toStatus;
  final String changedBy;
  final DateTime? changedAt;

  const OrderStatusHistory({
    required this.id,
    required this.fromStatus,
    required this.toStatus,
    required this.changedBy,
    required this.changedAt,
  });

  factory OrderStatusHistory.fromMap(String id, Map<String, dynamic> data) {
    final fromStatus = data['fromStatus'];
    final toStatus = data['toStatus'];
    final changedBy = data['changedBy'];
    final changedAt = data['changedAt'];
    if (fromStatus is! String ||
        toStatus is! String ||
        changedBy is! String ||
        (changedAt != null && changedAt is! Timestamp)) {
      throw const FormatException('Order status history is malformed.');
    }
    return OrderStatusHistory(
      id: id,
      fromStatus: fromStatus,
      toStatus: toStatus,
      changedBy: changedBy,
      changedAt: changedAt is Timestamp ? changedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'fromStatus': fromStatus,
    'toStatus': toStatus,
    'changedBy': changedBy,
    'changedAt': FieldValue.serverTimestamp(),
  };

  String get normalizedFromStatus => OrderStatus.normalizeLabel(fromStatus);

  String get normalizedToStatus => OrderStatus.normalizeLabel(toStatus);
}

class Order {
  static const double deliveryFee = AppConstants.deliveryFee;
  static const int maxDistinctProducts = AppConstants.maxDistinctProducts;
  static const String cashOnPickup = 'Cash on Pickup';
  static const String cashOnDelivery = 'Cash on Delivery';
  static const List<String> paymentMethods = [cashOnPickup, cashOnDelivery];

  static double calculateDeliveryFee({
    required bool isDelivery,
    required int volumeMilliGallons,
  }) =>
      isDelivery && volumeMilliGallons < Product.minimumDeliveryVolumeMilliGallons
      ? deliveryFee
      : 0.0;

  final String id;
  final String userId;
  final List<OrderItem> items;
  final String fulfillment;
  final String deliveryAddress;
  final String recipientName;
  final String recipientPhone;
  final String deliverySlotId;
  final double fee;
  final double total;
  final String paymentMethod;
  final String orderStatus;
  final String paymentStatus;
  final double paidAmount;
  final String lastPaymentActionId;
  final DateTime? createdAt;

  const Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.fulfillment,
    this.deliveryAddress = '',
    this.recipientName = '',
    this.recipientPhone = '',
    this.deliverySlotId = '',
    required this.fee,
    required this.total,
    required this.paymentMethod,
    this.orderStatus = 'Pending',
    this.paymentStatus = 'Unpaid',
    this.paidAmount = 0,
    this.lastPaymentActionId = '',
    this.createdAt,
  });

  OrderStatus? get status => OrderStatus.fromLabel(orderStatus);

  factory Order.fromMap(String id, Map<String, dynamic> data) {
    final rawItems = data['items'];
    final rawCreatedAt = data['createdAt'];
    if (rawItems is! List ||
        (rawCreatedAt != null && rawCreatedAt is! Timestamp)) {
      throw const FormatException('Order data is malformed.');
    }
    return Order(
      id: id,
      userId: _requiredString(data, 'userId'),
      items: rawItems
          .map((item) {
            if (item is! Map) {
              throw const FormatException('Order item data is malformed.');
            }
            return OrderItem.fromMap(Map<String, dynamic>.from(item));
          })
          .toList(growable: false),
      fulfillment: _requiredString(data, 'fulfillment'),
      deliveryAddress: _optionalString(data, 'deliveryAddress'),
      recipientName: _optionalString(data, 'recipientName'),
      recipientPhone: _optionalString(data, 'recipientPhone'),
      deliverySlotId: _optionalString(data, 'deliverySlotId'),
      fee: _requiredNumber(data, 'fee'),
      total: _requiredNumber(data, 'total'),
      paymentMethod: _requiredString(data, 'paymentMethod'),
      orderStatus: _optionalString(
        data,
        'orderStatus',
        defaultValue: OrderStatus.pending.label,
      ),
      paymentStatus: _optionalString(
        data,
        'paymentStatus',
        defaultValue: 'Unpaid',
      ),
      paidAmount: _optionalNumber(data, 'paidAmount', defaultValue: 0),
      lastPaymentActionId: _optionalString(data, 'lastPaymentActionId'),
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'items': items.map((item) => item.toMap()).toList(),
    'fulfillment': fulfillment,
    'deliveryAddress': deliveryAddress,
    'recipientName': recipientName,
    'recipientPhone': recipientPhone,
    'deliverySlotId': deliverySlotId,
    'fee': fee,
    'total': total,
    'paymentMethod': paymentMethod,
    'orderStatus': orderStatus,
    'paymentStatus': paymentStatus,
    'paidAmount': paidAmount,
    'createdAt': FieldValue.serverTimestamp(),
  };

  String get displayStatus => status?.label ?? orderStatus;

  bool get isFinal =>
      status == OrderStatus.delivered || status == OrderStatus.cancelled;

  /// Cash can be collected only at the handover point for the fulfillment type.
  bool get canConfirmCash {
    if (paymentStatus != 'Unpaid') return false;
    if (!paymentMethods.contains(paymentMethod)) return false;
    return switch (fulfillment) {
      'Pickup' =>
        status == OrderStatus.readyForPickup || status == OrderStatus.delivered,
      'Delivery' =>
        status == OrderStatus.onDelivery || status == OrderStatus.delivered,
      _ => false,
    };
  }

  bool canTransitionTo(OrderStatus next) {
    switch (status) {
      case OrderStatus.pending:
        return next == OrderStatus.confirmed || next == OrderStatus.cancelled;
      case OrderStatus.confirmed:
        return next == OrderStatus.preparing || next == OrderStatus.cancelled;
      case OrderStatus.preparing:
        return next == OrderStatus.cancelled ||
            (fulfillment == 'Delivery'
                ? next == OrderStatus.onDelivery
                : next == OrderStatus.readyForPickup);
      case OrderStatus.readyForPickup:
      case OrderStatus.onDelivery:
        return next == OrderStatus.delivered || next == OrderStatus.cancelled;
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
      case null:
        return false;
    }
  }

  List<OrderStatus> get timelineStatuses => fulfillment == 'Delivery'
      ? [
          OrderStatus.pending,
          OrderStatus.confirmed,
          OrderStatus.preparing,
          OrderStatus.onDelivery,
          OrderStatus.delivered,
        ]
      : [
          OrderStatus.pending,
          OrderStatus.confirmed,
          OrderStatus.preparing,
          OrderStatus.readyForPickup,
          OrderStatus.delivered,
        ];

  List<String> get timelineSteps =>
      timelineStatuses.map((status) => status.label).toList(growable: false);

  String get createdLabel {
    final date = createdAt;
    if (date == null) return '';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}';
  }
}

String _requiredString(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! String) throw FormatException('Order field "$key" is invalid.');
  return value;
}

String _optionalString(
  Map<String, dynamic> data,
  String key, {
  String defaultValue = '',
}) {
  final value = data[key];
  if (value == null) return defaultValue;
  if (value is! String) throw FormatException('Order field "$key" is invalid.');
  return value;
}

double _requiredNumber(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! num || !value.isFinite || value < 0) {
    throw FormatException('Order field "$key" is invalid.');
  }
  return value.toDouble();
}

double _optionalNumber(
  Map<String, dynamic> data,
  String key, {
  required double defaultValue,
}) {
  final value = data[key];
  if (value == null) return defaultValue;
  if (value is! num || !value.isFinite || value < 0) {
    throw FormatException('Order field "$key" is invalid.');
  }
  return value.toDouble();
}
