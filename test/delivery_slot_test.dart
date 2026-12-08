import 'package:aquera/core/models/delivery_slot.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the date and time as the stable slot ID', () {
    final date = DateTime(2026, 12, 4, 9, 15);

    expect(DeliverySlot.idFor(date), '2026-12-04-09:15');
    expect(
      DeliverySlot.scheduleLabel(DeliverySlot.idFor(date)),
      '2026-12-04 at 09:15',
    );
    expect(DeliverySlot.scheduleLabel('not-a-slot'), 'not-a-slot');
  });

  test('round trips slot capacity and open state', () {
    final date = DateTime(2026, 12, 4, 9, 15);
    final slot = DeliverySlot(
      id: DeliverySlot.idFor(date),
      startsAt: date,
      capacity: 8,
      bookedCount: 3,
      isOpen: true,
    );

    final restored = DeliverySlot.fromMap(
      slot.id,
      slot.toMap()..['startsAt'] = Timestamp.fromDate(date),
    );

    expect(restored.availableCount, 5);
    expect(restored.isOpen, isTrue);
    expect(restored.dateLabel, '2026-12-04');
    expect(restored.timeLabel, '09:15');
  });
}
