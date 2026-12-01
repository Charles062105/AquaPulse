import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';

/// Categorical water-tank visual built exclusively from float-switch states.
///
/// Does not compute or display tank volume, water depth, or exact percentages.
class WaterTankVisual extends StatelessWidget {
  const WaterTankVisual({
    super.key,
    required this.category,
    required this.lowSwitch,
    required this.middleSwitch,
    required this.highSwitch,
    this.height = 220,
  });

  final WaterLevelCategory category;
  final bool? lowSwitch;
  final bool? middleSwitch;
  final bool? highSwitch;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isError = category == WaterLevelCategory.sensorError;
    final tier = category.visualTier;
    final fillColor = isError
        ? AppTheme.errorRed.withValues(alpha: 0.16)
        : category.color.withValues(alpha: 0.25);
    final borderColor = isError ? AppTheme.errorRed : AppTheme.primaryBlue;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 5,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: AppTheme.backgroundLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 2.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Column(
                  children: [
                    _TankZone(
                      active: !isError && tier >= 3,
                      color: fillColor,
                      label: 'HIGH ZONE',
                      showDivider: true,
                    ),
                    _TankZone(
                      active: !isError && tier >= 2,
                      color: fillColor,
                      label: 'MIDDLE ZONE',
                      showDivider: true,
                    ),
                    _TankZone(
                      active: !isError && tier >= 1,
                      color: fillColor,
                      label: 'LOW ZONE',
                      showDivider: true,
                    ),
                    _TankZone(
                      active: !isError,
                      color: category == WaterLevelCategory.low
                          ? AppTheme.errorRed.withValues(alpha: 0.12)
                          : fillColor,
                      label: 'BASE',
                      showDivider: false,
                    ),
                  ],
                ),
                if (isError)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.errorRed),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: AppTheme.errorRed,
                            size: 28,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'SENSOR ERROR',
                            style: TextStyle(
                              color: AppTheme.errorRed,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 4,
          child: SizedBox(
            height: height,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SwitchIndicatorTile(label: 'High Switch', state: highSwitch),
                _SwitchIndicatorTile(
                  label: 'Middle Switch',
                  state: middleSwitch,
                ),
                _SwitchIndicatorTile(label: 'Low Switch', state: lowSwitch),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TankZone extends StatelessWidget {
  const _TankZone({
    required this.active,
    required this.color,
    required this.label,
    required this.showDivider,
  });

  final bool active;
  final Color color;
  final String label;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: active ? color : Colors.transparent,
          border: showDivider
              ? const Border(
                  bottom: BorderSide(
                    color: AppTheme.borderLight,
                    width: 1,
                  ),
                )
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: active ? AppTheme.textDarkGray : AppTheme.textMutedGray,
          ),
        ),
      ),
    );
  }
}

class _SwitchIndicatorTile extends StatelessWidget {
  const _SwitchIndicatorTile({
    required this.label,
    required this.state,
  });

  final String label;
  final bool? state;

  @override
  Widget build(BuildContext context) {
    final isOn = state == true;
    final isMissing = state == null;
    final color = isMissing
        ? AppTheme.errorRed
        : (isOn ? AppTheme.successGreen : AppTheme.textMutedGray);
    final stateText = isMissing ? 'INVALID' : (isOn ? 'ON' : 'OFF');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                Text(
                  stateText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

