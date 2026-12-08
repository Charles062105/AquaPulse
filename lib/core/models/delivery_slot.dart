import 'package:cloud_firestore/cloud_firestore.dart';

class DeliverySlot {
  final String id;
  final DateTime startsAt;
  final int capacity;
  final int bookedCount;
  final bool isOpen;

  const DeliverySlot({
    required this.id,
    required this.startsAt,
    required this.capacity,
    required this.bookedCount,
    required this.isOpen,
  });

  int get availableCount => capacity - bookedCount;
  bool get isAvailable =>
      isOpen && startsAt.isAfter(DateTime.now()) && availableCount > 0;

  static String idFor(DateTime dateTime) =>
      '${dateTime.year.toString().padLeft(4, '0')}-'
      '${dateTime.month.toString().padLeft(2, '0')}-'
      '${dateTime.day.toString().padLeft(2, '0')}-'
      '${dateTime.hour.toString().padLeft(2, '0')}:'
      '${dateTime.minute.toString().padLeft(2, '0')}';

  String get dateLabel =>
      '${startsAt.year.toString().padLeft(4, '0')}-'
      '${startsAt.month.toString().padLeft(2, '0')}-'
      '${startsAt.day.toString().padLeft(2, '0')}';

  String get timeLabel =>
      '${startsAt.hour.toString().padLeft(2, '0')}:'
      '${startsAt.minute.toString().padLeft(2, '0')}';

  /// Readable label for an ID produced by [idFor], such as `2026-12-04 at 09:15`.
  static String scheduleLabel(String slotId) {
    final separator = slotId.lastIndexOf('-');
    if (separator <= 0) return slotId;
    final date = slotId.substring(0, separator);
    final time = slotId.substring(separator + 1);
    final valid =
        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) &&
        RegExp(r'^\d{2}:\d{2}$').hasMatch(time);
    return valid ? '$date at $time' : slotId;
  }

  factory DeliverySlot.fromMap(String id, Map<String, dynamic> data) {
    final startsAt = data['startsAt'];
    final capacity = data['capacity'];
    final bookedCount = data['bookedCount'];
    final isOpen = data['open'];
    if (startsAt is! Timestamp ||
        capacity is! int ||
        bookedCount is! int ||
        isOpen is! bool ||
        capacity <= 0 ||
        bookedCount < 0 ||
        bookedCount > capacity) {
      throw const FormatException('Delivery slot data is malformed.');
    }
    return DeliverySlot(
      id: id,
      startsAt: startsAt.toDate(),
      capacity: capacity,
      bookedCount: bookedCount,
      isOpen: isOpen,
    );
  }

  Map<String, dynamic> toMap() => {
    'date': dateLabel,
    'time': timeLabel,
    'startsAt': Timestamp.fromDate(startsAt),
    'capacity': capacity,
    'bookedCount': bookedCount,
    'open': isOpen,
  };
}
