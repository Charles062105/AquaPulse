import 'package:aquera/features/admin/presentation/admin_delivery_slots_page.dart';
import 'package:aquera/features/delivery_slots/providers/delivery_slot_provider.dart';
import 'package:aquera/models/delivery_slot.dart';
import 'package:aquera/services/delivery_slot_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('schedule errors show guidance and can be retried', (
    tester,
  ) async {
    final service = _FailThenEmptyDeliverySlotService();
    final provider = DeliverySlotProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AdminDeliverySlotsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load delivery schedules.'), findsOneWidget);
    expect(find.textContaining('PERMISSION_DENIED'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('No delivery schedules yet.'), findsOneWidget);
    expect(service.watchCalls, 2);
  });
}

class _FailThenEmptyDeliverySlotService extends DeliverySlotService {
  int watchCalls = 0;

  _FailThenEmptyDeliverySlotService()
    : super(firestore: _UnusedFirebaseFirestore());

  @override
  Stream<List<DeliverySlot>> watchSlots() {
    watchCalls++;
    if (watchCalls == 1) {
      return Stream.error(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'PERMISSION_DENIED',
        ),
      );
    }
    return Stream.value(const []);
  }
}

class _UnusedFirebaseFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
