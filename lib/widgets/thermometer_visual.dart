import 'package:flutter/material.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';

/// Thermometer-style visual indicator displaying DS18B20 water temperature status.
class ThermometerVisual extends StatelessWidget {
  const ThermometerVisual({
    super.key,
    required this.temperature,
    required this.category,
  });

  final double? temperature;
  final TemperatureCategory category;

  @override
  Widget build(BuildContext context) {
    final color = category.color;
    // Clamp visual display range between 0°C and 50°C for the gauge bar.
    final normalizedFill = temperature == null || !temperature!.isFinite
        ? 0.0
        : ((temperature!.clamp(0.0, 50.0)) / 50.0);

    return Row(
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 130,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.backgroundLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderLight, width: 1.5),
              ),
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: normalizedFill,
                widthFactor: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -6),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.3),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.thermostat,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                temperature != null && temperature!.isFinite
                    ? '${temperature!.toStringAsFixed(1)} °C'
                    : '--.- °C',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 34,
                      color: color,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                category.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                category.description,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Normal range: '
                '${AppConfig.minNormalTemperatureCelsius.toStringAsFixed(0)}°C'
                ' – ${AppConfig.maxNormalTemperatureCelsius.toStringAsFixed(0)}°C',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMutedGray,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

