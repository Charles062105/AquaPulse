import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:aquera/core/models/delivery_slot.dart';

class DeliverySlotService {
  final FirebaseFirestore _firestore;

  DeliverySlotService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _slots =>
      _firestore.collection('deliverySlots');

  Stream<List<DeliverySlot>> watchSlots() {
    return _slots
        .orderBy('startsAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) =>
                    DeliverySlot.fromMap(document.id, document.data()),
              )
              .toList(growable: false),
        );
  }

  Future<void> saveSlot(DeliverySlot slot) async {
    if (slot.startsAt.minute % 15 != 0 ||
        slot.startsAt.second != 0 ||
        slot.startsAt.millisecond != 0 ||
        slot.startsAt.microsecond != 0) {
      throw ArgumentError('Delivery slots must begin on a 15-minute boundary.');
    }
    if (slot.capacity <= 0 ||
        slot.bookedCount < 0 ||
        slot.bookedCount > slot.capacity) {
      throw ArgumentError(
        'Capacity must be positive and cover active bookings.',
      );
    }
    if (slot.id != DeliverySlot.idFor(slot.startsAt)) {
      throw ArgumentError('Delivery slot ID must match its date and time.');
    }

    final document = _slots.doc(slot.id);
    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(document);
      if (current.exists) {
        final currentSlot = DeliverySlot.fromMap(current.id, current.data()!);
        if (slot.capacity < currentSlot.bookedCount) {
          throw ArgumentError(
            'Capacity cannot be lower than the current booked count.',
          );
        }
        transaction.update(document, {
          'capacity': slot.capacity,
          'open': slot.isOpen,
        });
      } else {
        if (!slot.startsAt.isAfter(DateTime.now()) || slot.bookedCount != 0) {
          throw ArgumentError(
            'New slots must be in the future and start with no bookings.',
          );
        }
        transaction.set(document, slot.toMap());
      }
    });
  }
}
