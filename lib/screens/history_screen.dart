import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/history_record.dart';
import '../providers/history_provider.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

/// Screen 7: History Screen with date filtering, detail inspection, and Load More pagination.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _pickCustomRange(
    BuildContext context,
    HistoryProvider provider,
  ) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: provider.customDateRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 7)),
            end: now,
          ),
    );
    if (picked != null) {
      provider.setCustomDateRange(picked);
    }
  }

  void _showRecordDetail(BuildContext context, HistoryRecord record) {
    final tempText = record.temperature != null
        ? '${record.temperature!.toStringAsFixed(1)} °C'
        : 'SENSOR UNAVAILABLE';

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'History Record Details',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                SensorRules.formatTimestamp(record.timestamp),
                style: const TextStyle(color: AppTheme.textMutedGray),
              ),
              const SizedBox(height: 16),
              _DetailRow(
                label: 'Record ID',
                value: record.id,
              ),
              _DetailRow(
                label: 'Water Level Category',
                value: record.waterLevelCategory.label,
              ),
              _DetailRow(
                label: 'Low Switch',
                value: _switchLabel(record.lowSwitch),
              ),
              _DetailRow(
                label: 'Middle Switch',
                value: _switchLabel(record.middleSwitch),
              ),
              _DetailRow(
                label: 'High Switch',
                value: _switchLabel(record.highSwitch),
              ),
              _DetailRow(
                label: 'Temperature',
                value: tempText,
              ),
              _DetailRow(
                label: 'Temperature Status',
                value: record.temperatureCategory.label,
              ),
            ],
          ),
        );
      },
    );
  }

  static String _switchLabel(bool? value) {
    if (value == null) return 'MISSING / INVALID';
    return value ? 'ON' : 'OFF';
  }

  @override
  Widget build(BuildContext context) {
    final historyProvider = context.watch<HistoryProvider>();
    final records = historyProvider.filteredRecords;

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            tooltip: historyProvider.newestFirst
                ? 'Showing newest first (tap for oldest first)'
                : 'Showing oldest first (tap for newest first)',
            onPressed: historyProvider.toggleSortOrder,
            icon: Icon(
              historyProvider.newestFirst
                  ? Icons.arrow_downward
                  : Icons.arrow_upward,
            ),
          ),
          IconButton(
            tooltip: 'Refresh history',
            onPressed: historyProvider.loadInitialHistory,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            provider: historyProvider,
            onPickCustomRange: () =>
                _pickCustomRange(context, historyProvider),
          ),
          Expanded(
            child: _buildListBody(context, historyProvider, records),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody(
    BuildContext context,
    HistoryProvider provider,
    List<HistoryRecord> records,
  ) {
    if (provider.isLoading && !provider.hasLoadedOnce) {
      return const LoadingStateView(message: 'Loading historical records...');
    }

    if (provider.errorMessage != null && records.isEmpty) {
      return ErrorStateView(
        message: provider.errorMessage!,
        onRetry: provider.loadInitialHistory,
      );
    }

    if (records.isEmpty) {
      final isFiltered = provider.dateFilter != HistoryDateFilter.all;
      return EmptyStateView(
        icon: Icons.history_toggle_off,
        title: isFiltered
            ? 'No Matching History Records'
            : 'No History Records Found',
        message: isFiltered
            ? 'No loaded records match the selected date filter.'
            : 'Historical water-level and temperature entries under /history will appear here.',
        actionLabel: isFiltered ? 'Clear Filter' : 'Refresh',
        onAction: isFiltered
            ? () => provider.setDateFilter(HistoryDateFilter.all)
            : provider.loadInitialHistory,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadInitialHistory,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: records.length + (provider.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == records.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: OutlinedButton.icon(
                onPressed: provider.isLoadingMore
                    ? null
                    : provider.loadMoreHistory,
                icon: provider.isLoadingMore
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more),
                label: Text(
                  provider.isLoadingMore ? 'Loading More...' : 'Load More',
                ),
              ),
            );
          }

          final record = records[index];
          final waterCat = record.waterLevelCategory;
          final tempCat = record.temperatureCategory;
          final tempStr = record.temperature != null
              ? '${record.temperature!.toStringAsFixed(1)} °C'
              : 'Unavailable';

          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              onTap: () => _showRecordDetail(context, record),
              leading: CircleAvatar(
                backgroundColor: waterCat.color.withValues(alpha: 0.14),
                child: Icon(Icons.water_drop, color: waterCat.color),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      waterCat.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  StatusBadge(
                    label: tempStr,
                    color: tempCat.color,
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Temp Status: ${tempCat.label}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      SensorRules.formatTimestamp(record.timestamp),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMutedGray,
                      ),
                    ),
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.provider,
    required this.onPickCustomRange,
  });

  final HistoryProvider provider;
  final VoidCallback onPickCustomRange;

  @override
  Widget build(BuildContext context) {
    final customRange = provider.customDateRange;
    final customLabel = customRange == null
        ? 'Custom Range'
        : '${DateFormat('MMM d').format(customRange.start)} - ${DateFormat('MMM d').format(customRange.end)}';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: HistoryDateFilter.values.map((filter) {
          final isSelected = provider.dateFilter == filter;
          final label =
              filter == HistoryDateFilter.custom ? customLabel : filter.label;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isSelected,
              label: Text(label),
              onSelected: (_) {
                if (filter == HistoryDateFilter.custom) {
                  onPickCustomRange();
                } else {
                  provider.setDateFilter(filter);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textMutedGray),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

