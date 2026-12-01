import 'package:aquera/features/delivery_slots/providers/delivery_slot_provider.dart';
import 'package:aquera/models/delivery_slot.dart';
import 'package:aquera/services/delivery_slot_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'restarts the slot stream when the authenticated user changes',
    () async {
      final service = _FakeDeliverySlotService();
      final provider = DeliverySlotProvider(service: service);
      addTearDown(provider.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(service.watchCalls, 1);
      provider.bindToUser('customer-1');
      await Future<void>.delayed(Duration.zero);

      expect(service.watchCalls, 2);
      provider.bindToUser('customer-1');
      expect(service.watchCalls, 2);
    },
  );
}

class _FakeDeliverySlotService implements DeliverySlotService {
  int watchCalls = 0;

  @override
  Stream<List<DeliverySlot>> watchSlots() {
    watchCalls++;
    return Stream.value(const []);
  }

  @override
  Future<void> saveSlot(DeliverySlot slot) async {}
}
