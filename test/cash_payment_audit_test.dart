import 'package:aquera/core/models/cash_payment_audit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses immutable cash-payment audit details', () {
    final createdAt = DateTime(2026, 11, 25, 10);
    final audit = CashPaymentAudit.fromMap({
      'actionType': 'cashPayment',
      'orderId': 'order-1',
      'adminUid': 'admin-1',
      'amount': 75,
      'createdAt': Timestamp.fromDate(createdAt),
    });

    expect(audit.orderId, 'order-1');
    expect(audit.adminUid, 'admin-1');
    expect(audit.amount, 75);
    expect(audit.createdAt, createdAt);
  });

  test('rejects non-payment action records', () {
    expect(
      () => CashPaymentAudit.fromMap({
        'actionType': 'orderStatus',
        'orderId': 'order-1',
        'adminUid': 'admin-1',
        'amount': 75,
      }),
      throwsFormatException,
    );
  });

  test('rejects non-finite payment amounts', () {
    expect(
      () => CashPaymentAudit.fromMap({
        'actionType': 'cashPayment',
        'orderId': 'order-1',
        'adminUid': 'admin-1',
        'amount': double.infinity,
      }),
      throwsFormatException,
    );
  });
}
