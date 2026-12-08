import 'package:aquera/features/admin/admin_delivery_slots_page.dart';
import 'package:aquera/features/delivery/delivery_slot_provider.dart';
import 'package:aquera/core/models/delivery_slot.dart';
import 'package:aquera/core/services/delivery_slot_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('new schedules reject off-quarter times before saving', (
    tester,
  ) async {
    final service = _EmptyDeliverySlotService();
    final provider = DeliverySlotProvider(service: service);
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AdminDeliverySlotsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create slot'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Time').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();

    final minuteField = find
        .descendant(
          of: find.byType(TimePickerDialog),
          matching: find.byType(TextField),
        )
        .at(1);
    await tester.enterText(minuteField, '07');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a time on a 15-minute boundary.'), findsOneWidget);
    expect(service.saveCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('schedule errors show guidance and can be retried', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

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

    expect(tester.takeException(), isNull);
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

class _EmptyDeliverySlotService extends DeliverySlotService {
  int saveCalls = 0;

  _EmptyDeliverySlotService() : super(firestore: _UnusedFirebaseFirestore());

  @override
  Stream<List<DeliverySlot>> watchSlots() => Stream.value(const []);

  @override
  Future<void> saveSlot(DeliverySlot slot) async {
    saveCalls++;
  }
}

class _UnusedFirebaseFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
