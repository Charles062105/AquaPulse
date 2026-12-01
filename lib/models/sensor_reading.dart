import '../utils/sensor_rules.dart';

/// Represents the current sensor telemetry read from Firebase `/current`.
class SensorReading {
  const SensorReading({
    required this.lowSwitch,
    required this.middleSwitch,
    required this.highSwitch,
    required this.temperature,
    required this.timestamp,
    this.rawWaterLevel,
    this.rawTemperatureStatus,
  });

  final bool? lowSwitch;
  final bool? middleSwitch;
  final bool? highSwitch;
  final double? temperature;
  final DateTime? timestamp;
  final String? rawWaterLevel;
  final String? rawTemperatureStatus;

  factory SensorReading.fromMap(Map<String, dynamic> map) {
    return SensorReading(
      lowSwitch: SensorRules.parseBool(map['lowSwitch']),
      middleSwitch: SensorRules.parseBool(map['middleSwitch']),
      highSwitch: SensorRules.parseBool(map['highSwitch']),
      temperature: SensorRules.parseDouble(map['temperature']),
      timestamp: SensorRules.parseTimestamp(map['timestamp']),
      rawWaterLevel: map['waterLevel']?.toString(),
      rawTemperatureStatus: map['temperatureStatus']?.toString(),
    );
  }

  /// Always derives water-level category strictly from the three float switches.
  WaterLevelCategory get waterLevelCategory => SensorRules.classifyWaterLevel(
        lowSwitch: lowSwitch,
        middleSwitch: middleSwitch,
        highSwitch: highSwitch,
      );

  /// Always derives temperature classification from centralized °C thresholds.
  TemperatureCategory get temperatureCategory =>
      SensorRules.classifyTemperature(temperature);

  bool get isTemperatureAvailable =>
      temperatureCategory != TemperatureCategory.sensorUnavailable;

  bool isStale({DateTime? now}) =>
      SensorRules.isDataStale(timestamp, now: now);
}

