import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/admin_navigation_bar.dart';
import 'package:aquera/features/delivery/delivery_slot_provider.dart';
import 'package:aquera/core/models/delivery_slot.dart';

class AdminDeliverySlotsPage extends StatelessWidget {
  const AdminDeliverySlotsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeliverySlotProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery schedules')),
      bottomNavigationBar: const AdminNavigationBar(selectedIndex: 4),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editSlot(context),
        icon: const Icon(Icons.add),
        label: const Text('Create slot'),
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : provider.error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 40,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load delivery schedules.',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Check your connection and account permissions, then try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: provider.reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : provider.slots.isEmpty
          ? const Center(child: Text('No delivery schedules yet.'))
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: provider.slots.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final slot = provider.slots[index];
                return ListTile(
                  title: Text('${slot.dateLabel} · ${slot.timeLabel}'),
                  subtitle: Text(
                    '${slot.bookedCount}/${slot.capacity} booked · '
                    '${slot.isOpen ? 'Open' : 'Closed'}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Edit delivery slot',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editSlot(context, slot),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _editSlot(BuildContext context, [DeliverySlot? existing]) async {
    final capacityController = TextEditingController(
      text: '${existing?.capacity ?? 10}',
    );
    var date = existing?.startsAt ?? _nextSlotTime();
    var time = TimeOfDay.fromDateTime(date);
    var isOpen = existing?.isOpen ?? true;
    String? scheduleError;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(existing == null ? 'Create delivery slot' : 'Edit slot'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date'),
                  subtitle: Text(_dateLabel(date)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: existing != null
                      ? null
                      : () async {
                          final selected = await showDatePicker(
                            context: context,
                            initialDate: date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (selected != null) {
                            setDialogState(() {
                              scheduleError = null;
                              date = DateTime(
                                selected.year,
                                selected.month,
                                selected.day,
                                time.hour,
                                time.minute,
                              );
                            });
                          }
                        },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Time'),
                  subtitle: Text(time.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: existing != null
                      ? null
                      : () async {
                          final selected = await showTimePicker(
                            context: context,
                            initialTime: time,
                          );
                          if (selected != null) {
                            setDialogState(() {
                              scheduleError = null;
                              time = selected;
                              date = DateTime(
                                date.year,
                                date.month,
                                date.day,
                                time.hour,
                                time.minute,
                              );
                            });
                          }
                        },
                ),
                if (scheduleError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      scheduleError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                TextFormField(
                  controller: capacityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Capacity'),
                  validator: (value) {
                    final capacity = int.tryParse(value ?? '');
                    if (capacity == null || capacity < 1) {
                      return 'Capacity must be at least one.';
                    }
                    if (capacity < (existing?.bookedCount ?? 0)) {
                      return 'Capacity cannot be below booked count.';
                    }
                    return null;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Open for booking'),
                  value: isOpen,
                  onChanged: (value) => setDialogState(() => isOpen = value),
                ),
                if (existing != null)
                  const Text(
                    'Date and time cannot change after creating a slot.',
                  )
                else
                  const Text('Choose times on 15-minute boundaries.'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                if (existing == null) {
                  if (time.minute % 15 != 0) {
                    setDialogState(
                      () => scheduleError =
                          'Choose a time on a 15-minute boundary.',
                    );
                    return;
                  }
                  if (!date.isAfter(DateTime.now())) {
                    setDialogState(
                      () => scheduleError = 'Choose a future date and time.',
                    );
                    return;
                  }
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      final slot = DeliverySlot(
        id: DeliverySlot.idFor(date),
        startsAt: date,
        capacity: int.parse(capacityController.text),
        bookedCount: existing?.bookedCount ?? 0,
        isOpen: isOpen,
      );
      final provider = context.read<DeliverySlotProvider>();
      final success = await provider.saveSlot(slot);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Delivery slot saved.'
                  : provider.error ?? 'Unable to save delivery slot.',
            ),
          ),
        );
      }
    }
    capacityController.dispose();
  }

  static DateTime _nextSlotTime() {
    final now = DateTime.now();
    final nextQuarter = ((now.minute ~/ 15) + 1) * 15;
    return DateTime(now.year, now.month, now.day, now.hour, nextQuarter);
  }

  static String _dateLabel(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
