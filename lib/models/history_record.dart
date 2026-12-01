import '../utils/sensor_rules.dart';

/// Represents a historical telemetry entry under Firebase `/history/{id}`.
class HistoryRecord {
  const HistoryRecord({
    required this.id,
    required this.lowSwitch,
    required this.middleSwitch,
    required this.highSwitch,
    required this.temperature,
    required this.timestamp,
    this.rawWaterLevel,
  });

  final String id;
  final bool? lowSwitch;
  final bool? middleSwitch;
  final bool? highSwitch;
  final double? temperature;
  final DateTime? timestamp;
  final String? rawWaterLevel;

  factory HistoryRecord.fromMap(String id, Map<String, dynamic> map) {
    return HistoryRecord(
      id: id,
      lowSwitch: SensorRules.parseBool(map['lowSwitch']),
      middleSwitch: SensorRules.parseBool(map['middleSwitch']),
      highSwitch: SensorRules.parseBool(map['highSwitch']),
      temperature: SensorRules.parseDouble(map['temperature']),
      timestamp: SensorRules.parseTimestamp(map['timestamp']),
      rawWaterLevel: map['waterLevel']?.toString(),
    );
  }

  WaterLevelCategory get waterLevelCategory => SensorRules.classifyWaterLevel(
        lowSwitch: lowSwitch,
        middleSwitch: middleSwitch,
        highSwitch: highSwitch,
      );

  TemperatureCategory get temperatureCategory =>
      SensorRules.classifyTemperature(temperature);

  bool get hasValidTimestamp => timestamp != null;
}

