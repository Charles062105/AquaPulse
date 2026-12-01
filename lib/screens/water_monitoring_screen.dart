import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/monitoring_provider.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';
import '../widgets/device_connection_panel.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';
import '../widgets/water_tank_visual.dart';

/// Screen 5: Water-Level Monitoring screen displaying the categorical tank
/// illustration and individual float-switch states.
class WaterMonitoringScreen extends StatelessWidget {
  const WaterMonitoringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final monitoring = context.watch<MonitoringProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Water-Level Monitoring')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: DeviceConnectionPanel(),
          ),
          Expanded(child: _buildBody(context, monitoring)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, MonitoringProvider monitoring) {
    if (monitoring.isCurrentLoading && monitoring.currentReading == null) {
      return const LoadingStateView(
        message: 'Loading water-level sensor data...',
      );
    }

    if (monitoring.currentError != null && monitoring.currentReading == null) {
      return ErrorStateView(
        message: monitoring.currentError!,
        onRetry: monitoring.refreshMonitoring,
      );
    }

    final reading = monitoring.currentReading;
    if (reading == null) {
      return EmptyStateView(
        icon: Icons.water_drop_outlined,
        title: 'No Water-Level Data',
        message:
            'No float-switch readings are currently stored under /current in Firebase.',
        actionLabel: 'Refresh',
        onAction: monitoring.refreshMonitoring,
      );
    }

    final category = reading.waterLevelCategory;
    final isError = category == WaterLevelCategory.sensorError;
    final isStale = monitoring.isSensorDataStale;

    return RefreshIndicator(
      onRefresh: () async => monitoring.refreshMonitoring(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isError) ...[
            const AlertBanner(
              title: 'SENSOR ERROR',
              message:
                  'Invalid or missing float-switch state combination detected. Inspect physical float switches.',
              color: AppTheme.errorRed,
              icon: Icons.warning_amber_rounded,
            ),
            const SizedBox(height: 12),
          ],
          if (isStale) ...[
            AlertBanner(
              title: 'Outdated Water-Level Reading',
              message:
                  'Last update was ${SensorRules.formatRelativeAge(reading.timestamp)}. Readings may no longer be current.',
              color: AppTheme.warningOrange,
              icon: Icons.schedule,
            ),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tank Status',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      StatusBadge(
                        label: category.label,
                        color: category.color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    category.description,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  WaterTankVisual(
                    category: category,
                    lowSwitch: reading.lowSwitch,
                    middleSwitch: reading.middleSwitch,
                    highSwitch: reading.highSwitch,
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: AppTheme.borderLight),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Last Updated',
                        style: TextStyle(
                          color: AppTheme.textMutedGray,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        SensorRules.formatTimestamp(reading.timestamp),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Float Switch Breakdown',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _SwitchDetailRow(
                    name: 'Low Switch',
                    description: 'Detects minimum reserve water level',
                    state: reading.lowSwitch,
                  ),
                  const Divider(height: 20, color: AppTheme.borderLight),
                  _SwitchDetailRow(
                    name: 'Middle Switch',
                    description: 'Detects normal operating water level',
                    state: reading.middleSwitch,
                  ),
                  const Divider(height: 20, color: AppTheme.borderLight),
                  _SwitchDetailRow(
                    name: 'High Switch',
                    description: 'Detects nearly full water level',
                    state: reading.highSwitch,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchDetailRow extends StatelessWidget {
  const _SwitchDetailRow({
    required this.name,
    required this.description,
    required this.state,
  });

  final String name;
  final String description;
  final bool? state;

  @override
  Widget build(BuildContext context) {
    final isMissing = state == null;
    final isOn = state == true;
    final color = isMissing
        ? AppTheme.errorRed
        : (isOn ? AppTheme.successGreen : AppTheme.textMutedGray);
    final label = isMissing ? 'INVALID' : (isOn ? 'ON' : 'OFF');

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  color: AppTheme.textMutedGray,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
        StatusBadge(
          label: label,
          color: color,
          icon: isMissing
              ? Icons.error_outline
              : (isOn ? Icons.toggle_on : Icons.toggle_off_outlined),
        ),
      ],
    );
  }
}
