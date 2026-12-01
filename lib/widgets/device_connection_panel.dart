import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/monitoring_provider.dart';
import 'status_badge.dart';

/// Shared connection control and status used by every monitoring screen.
class DeviceConnectionPanel extends StatelessWidget {
  const DeviceConnectionPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final monitoring = context.watch<MonitoringProvider>();
    final state = monitoring.connectionCheckState;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Device Connection',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                StatusBadge(label: state.label, color: state.color),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              monitoring.connectionMessage,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: monitoring.isCheckingConnection
                    ? null
                    : monitoring.connectDevice,
                icon: monitoring.isCheckingConnection
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bluetooth_searching),
                label: Text(
                  monitoring.isCheckingConnection
                      ? 'Connecting...'
                      : 'Connect Device',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
