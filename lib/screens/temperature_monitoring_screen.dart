import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/monitoring_provider.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';
import '../widgets/device_connection_panel.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';
import '../widgets/temperature_chart.dart';
import '../widgets/thermometer_visual.dart';

/// Screen 6: Temperature Monitoring screen with thermometer indicator and FL Chart history.
class TemperatureMonitoringScreen extends StatelessWidget {
  const TemperatureMonitoringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final monitoring = context.watch<MonitoringProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Temperature Monitoring')),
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
        message: 'Loading DS18B20 temperature telemetry...',
      );
    }

    final reading = monitoring.currentReading;
    final category =
        reading?.temperatureCategory ?? TemperatureCategory.sensorUnavailable;
    final isAvailable = reading?.isTemperatureAvailable ?? false;
    final isStale = reading != null && monitoring.isSensorDataStale;

    return RefreshIndicator(
      onRefresh: () async => monitoring.refreshMonitoring(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (monitoring.currentError != null) ...[
            AlertBanner(
              title: 'Unable to Load Temperature Data',
              message: monitoring.currentError!,
              color: AppTheme.errorRed,
              icon: Icons.error_outline,
            ),
            const SizedBox(height: 12),
          ],
          if (reading == null && monitoring.currentError == null) ...[
            const AlertBanner(
              title: 'No Temperature Data',
              message:
                  'No current DS18B20 reading is available under /current in Firebase.',
              color: AppTheme.textMutedGray,
              icon: Icons.thermostat_outlined,
            ),
            const SizedBox(height: 12),
          ],
          if (reading != null && !isAvailable) ...[
            const AlertBanner(
              title: 'SENSOR UNAVAILABLE',
              message:
                  'DS18B20 temperature reading is null or invalid. Check sensor connection in Firebase.',
              color: AppTheme.errorRed,
              icon: Icons.sensors_off,
            ),
            const SizedBox(height: 12),
          ],
          if (isStale) ...[
            AlertBanner(
              title: 'Outdated Temperature Reading',
              message:
                  'Latest temperature timestamp is ${SensorRules.formatRelativeAge(reading.timestamp)}.',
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
                        'DS18B20 Sensor',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      StatusBadge(label: category.label, color: category.color),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    category.description,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  ThermometerVisual(
                    temperature: reading?.temperature,
                    category: category,
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: AppTheme.borderLight),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Latest Reading',
                        style: TextStyle(
                          color: AppTheme.textMutedGray,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        reading?.timestamp == null
                            ? 'No current sensor timestamp'
                            : SensorRules.formatTimestamp(reading!.timestamp),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Temperature History (°C)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (monitoring.isHistoryLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Dashed lines mark normal operating bounds (20°C – 35°C).',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMutedGray,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (monitoring.historyError != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        monitoring.historyError!,
                        style: const TextStyle(color: AppTheme.errorRed),
                      ),
                    )
                  else
                    TemperatureHistoryChart(records: monitoring.recentHistory),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
