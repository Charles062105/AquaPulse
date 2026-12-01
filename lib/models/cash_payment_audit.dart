import 'package:cloud_firestore/cloud_firestore.dart';

class CashPaymentAudit {
  final String orderId;
  final String adminUid;
  final double amount;
  final DateTime? createdAt;

  const CashPaymentAudit({
    required this.orderId,
    required this.adminUid,
    required this.amount,
    this.createdAt,
  });

  factory CashPaymentAudit.fromMap(Map<String, dynamic> data) {
    final rawAmount = data['amount'];
    final rawCreatedAt = data['createdAt'];
    if (data['actionType'] != 'cashPayment' ||
        rawAmount is! num ||
        !rawAmount.isFinite ||
        rawAmount <= 0 ||
        (rawCreatedAt != null && rawCreatedAt is! Timestamp)) {
      throw const FormatException('Cash payment audit data is malformed.');
    }

    final orderId = data['orderId'];
    final adminUid = data['adminUid'];
    if (orderId is! String ||
        orderId.isEmpty ||
        adminUid is! String ||
        adminUid.isEmpty) {
      throw const FormatException('Cash payment audit data is malformed.');
    }

    return CashPaymentAudit(
      orderId: orderId,
      adminUid: adminUid,
      amount: rawAmount.toDouble(),
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }
}
