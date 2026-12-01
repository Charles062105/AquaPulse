import 'package:flutter/material.dart';

import '../models/history_record.dart';
import '../services/database_service.dart';
import '../utils/app_config.dart';
import '../utils/error_mapper.dart';

/// Available date filter presets on the History screen.
enum HistoryDateFilter {
  all('All Dates'),
  today('Today'),
  last7Days('Last 7 Days'),
  custom('Custom Range');

  const HistoryDateFilter(this.label);
  final String label;
}

/// Manages paginated history loading, chronological ordering, and date filtering.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider({required this._databaseService});

  final DatabaseService _databaseService;

  String? _uid;
  final List<HistoryRecord> _records = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  bool _hasLoadedOnce = false;
  bool _newestFirst = true;
  String? _errorMessage;

  HistoryDateFilter _dateFilter = HistoryDateFilter.all;
  DateTimeRange? _customDateRange;

  Object? _cursorValue;
  String? _cursorKey;
  int _requestGeneration = 0;

  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  bool get hasLoadedOnce => _hasLoadedOnce;
  bool get newestFirst => _newestFirst;
  String? get errorMessage => _errorMessage;
  HistoryDateFilter get dateFilter => _dateFilter;
  DateTimeRange? get customDateRange => _customDateRange;

  /// Returns loaded records filtered by the active date filter and ordered chronologically.
  List<HistoryRecord> get filteredRecords {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);

    final filtered = _records.where((record) {
      if (_dateFilter == HistoryDateFilter.all) return true;
      final ts = record.timestamp?.toLocal();
      if (ts == null) return false;

      switch (_dateFilter) {
        case HistoryDateFilter.all:
          return true;
        case HistoryDateFilter.today:
          return !ts.isBefore(startOfToday);
        case HistoryDateFilter.last7Days:
          final sevenDaysAgo = startOfToday.subtract(const Duration(days: 6));
          return !ts.isBefore(sevenDaysAgo);
        case HistoryDateFilter.custom:
          final range = _customDateRange;
          if (range == null) return true;
          final start = DateTime(
            range.start.year,
            range.start.month,
            range.start.day,
          );
          final endExclusive = DateTime(
            range.end.year,
            range.end.month,
            range.end.day,
          ).add(const Duration(days: 1));
          return !ts.isBefore(start) && ts.isBefore(endExclusive);
      }
    }).toList();

    filtered.sort((a, b) {
      final aMs = a.timestamp?.millisecondsSinceEpoch ?? 0;
      final bMs = b.timestamp?.millisecondsSinceEpoch ?? 0;
      return _newestFirst ? bMs.compareTo(aMs) : aMs.compareTo(bMs);
    });

    return filtered;
  }

  void updateAuthUid(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _requestGeneration++;
    _records.clear();
    _isLoading = false;
    _isLoadingMore = false;
    _hasMore = false;
    _hasLoadedOnce = false;
    _errorMessage = null;
    _cursorValue = null;
    _cursorKey = null;

    if (uid != null) {
      Future.microtask(() {
        if (_uid == uid) {
          loadInitialHistory();
        }
      });
    } else {
      Future.microtask(() {
        if (_uid == null) {
          notifyListeners();
        }
      });
    }
  }

  Future<void> loadInitialHistory() async {
    if (_uid == null) return;
    final generation = ++_requestGeneration;
    _isLoading = true;
    _isLoadingMore = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final page = await _databaseService.fetchHistoryPage(
        limit: AppConfig.historyPageSize,
      );
      if (generation != _requestGeneration) return;
      _records
        ..clear()
        ..addAll(page.records);
      _hasMore = page.hasMore;
      _cursorValue = page.nextCursorValue;
      _cursorKey = page.nextCursorKey;
      _hasLoadedOnce = true;
    } catch (e) {
      if (generation == _requestGeneration) {
        _errorMessage = ErrorMapper.mapDatabaseError(e);
      }
    } finally {
      if (generation == _requestGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreHistory() async {
    if (_uid == null || _isLoadingMore || !_hasMore || _cursorValue == null) {
      return;
    }

    final generation = _requestGeneration;
    _isLoadingMore = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final page = await _databaseService.fetchHistoryPage(
        limit: AppConfig.historyPageSize,
        endBeforeValue: _cursorValue,
        endBeforeKey: _cursorKey,
      );
      if (generation != _requestGeneration) return;

      final existingIds = _records.map((r) => r.id).toSet();
      for (final record in page.records) {
        if (!existingIds.contains(record.id)) {
          _records.add(record);
        }
      }

      _hasMore = page.hasMore;
      _cursorValue = page.nextCursorValue;
      _cursorKey = page.nextCursorKey;
    } catch (e) {
      if (generation == _requestGeneration) {
        _errorMessage = ErrorMapper.mapDatabaseError(e);
      }
    } finally {
      if (generation == _requestGeneration) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  void setDateFilter(HistoryDateFilter filter) {
    _dateFilter = filter;
    if (filter != HistoryDateFilter.custom) {
      _customDateRange = null;
    }
    notifyListeners();
  }

  void setCustomDateRange(DateTimeRange range) {
    _customDateRange = range;
    _dateFilter = HistoryDateFilter.custom;
    notifyListeners();
  }

  void toggleSortOrder() {
    _newestFirst = !_newestFirst;
    notifyListeners();
  }
}
