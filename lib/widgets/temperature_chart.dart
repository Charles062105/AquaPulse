import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/history_record.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';

/// Displays historical water temperature readings in °C using FL Chart.
class TemperatureHistoryChart extends StatelessWidget {
  const TemperatureHistoryChart({
    super.key,
    required this.records,
  });

  final List<HistoryRecord> records;

  @override
  Widget build(BuildContext context) {
    final validPoints = records
        .where((r) =>
            r.temperature != null &&
            r.temperature!.isFinite &&
            r.timestamp != null)
        .toList()
      ..sort((a, b) => a.timestamp!.compareTo(b.timestamp!));

    if (validPoints.isEmpty) {
      return Container(
        height: 220,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.backgroundLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.show_chart,
                size: 36,
                color: AppTheme.textMutedGray,
              ),
              SizedBox(height: 8),
              Text(
                'No temperature history available yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textMutedGray,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final spots = <FlSpot>[];
    double minTemp = AppConfig.minNormalTemperatureCelsius;
    double maxTemp = AppConfig.maxNormalTemperatureCelsius;

    for (var i = 0; i < validPoints.length; i++) {
      final temp = validPoints[i].temperature!;
      if (temp < minTemp) minTemp = temp;
      if (temp > maxTemp) maxTemp = temp;
      spots.add(FlSpot(i.toDouble(), temp));
    }

    final chartMinY = (minTemp - 5).floorToDouble();
    final chartMaxY = (maxTemp + 5).ceilToDouble();
    final xInterval = validPoints.length <= 4
        ? 1.0
        : (validPoints.length / 4).ceilToDouble();

    return SizedBox(
      height: 240,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: validPoints.length > 1
              ? (validPoints.length - 1).toDouble()
              : 1.0,
          minY: chartMinY,
          maxY: chartMaxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 5,
            getDrawingHorizontalLine: (value) => const FlLine(
              color: AppTheme.borderLight,
              strokeWidth: 1,
            ),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: AppConfig.minNormalTemperatureCelsius,
                color: AppTheme.secondaryLightBlue.withValues(alpha: 0.55),
                strokeWidth: 1.2,
                dashArray: [5, 5],
              ),
              HorizontalLine(
                y: AppConfig.maxNormalTemperatureCelsius,
                color: AppTheme.warningOrange.withValues(alpha: 0.65),
                strokeWidth: 1.2,
                dashArray: [5, 5],
              ),
            ],
          ),
          borderData: FlBorderData(
            show: true,
            border: const Border(
              left: BorderSide(color: AppTheme.borderLight),
              bottom: BorderSide(color: AppTheme.borderLight),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: 5,
                getTitlesWidget: (value, meta) {
                  return SideTitleWidget(
                    meta: meta,
                    space: 6,
                    child: Text(
                      '${value.toInt()}°C',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMutedGray,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: xInterval,
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if (index < 0 || index >= validPoints.length) {
                    return const SizedBox.shrink();
                  }
                  final dt = validPoints[index].timestamp!.toLocal();
                  return SideTitleWidget(
                    meta: meta,
                    space: 8,
                    child: Text(
                      DateFormat('HH:mm').format(dt),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textMutedGray,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final index = spot.x.round();
                  final dt = (index >= 0 && index < validPoints.length)
                      ? validPoints[index].timestamp!.toLocal()
                      : null;
                  final timeStr = dt != null
                      ? DateFormat('MMM d, HH:mm').format(dt)
                      : '';
                  return LineTooltipItem(
                    '${spot.y.toStringAsFixed(1)} °C\n$timeStr',
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: AppTheme.primaryBlue,
              barWidth: 3,
              dotData: FlDotData(
                show: validPoints.length <= 20,
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppTheme.secondaryLightBlue.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

