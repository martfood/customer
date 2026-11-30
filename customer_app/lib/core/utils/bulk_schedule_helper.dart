import 'dart:math';

class BulkDeliveryDate {
  final String dateKey; // YYYY-MM-DD
  final String displayLabel; // e.g. "Tomorrow, Tue 2 Dec" or "Wed, 3 Dec"
  final DateTime date;

  const BulkDeliveryDate({
    required this.dateKey,
    required this.displayLabel,
    required this.date,
  });
}

class BulkTimeWindow {
  final String id;
  final String label;
  final String startTime;
  final String endTime;
  final bool enabled;

  const BulkTimeWindow({
    required this.id,
    required this.label,
    required this.startTime,
    required this.endTime,
    required this.enabled,
  });

  factory BulkTimeWindow.fromMap(Map<String, dynamic> map) {
    return BulkTimeWindow(
      id: (map['id'] ?? '').toString(),
      label: (map['label'] ?? '').toString(),
      startTime: (map['startTime'] ?? '').toString(),
      endTime: (map['endTime'] ?? '').toString(),
      enabled: map['enabled'] == true,
    );
  }
}

class BulkScheduleResult {
  final bool isEnabled;
  final int effectivePrepDays;
  final bool isAfterCutoff;
  final String dailyCutoffTime;
  final List<BulkDeliveryDate> dates;
  final List<BulkTimeWindow> timeWindows;

  const BulkScheduleResult({
    required this.isEnabled,
    required this.effectivePrepDays,
    required this.isAfterCutoff,
    required this.dailyCutoffTime,
    required this.dates,
    required this.timeWindows,
  });
}

class BulkScheduleHelper {
  static const List<String> _weekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _defaultWorkingDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  static String formatLeadTimeLabel(int prepDays) {
    return prepDays <= 1 ? 'Next-day delivery' : '$prepDays-day prep';
  }

  static String formatCutoffTime(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return hhmm;
    final hour = int.tryParse(parts[0]) ?? 16;
    final minute = int.tryParse(parts[1]) ?? 0;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final minStr = minute.toString().padLeft(2, '0');
    return '$displayHour:$minStr $period';
  }

  static String toDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _formatDisplayLabel(DateTime date, DateTime today) {
    final diffDays = DateTime(date.year, date.month, date.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    final weekday = _weekdayNames[date.weekday - 1];
    final month = _monthNames[date.month - 1];
    if (diffDays == 0) {
      return 'Today, ${date.day} $month';
    } else if (diffDays == 1) {
      return 'Tomorrow, $weekday ${date.day} $month';
    }
    return '$weekday, ${date.day} $month';
  }

  static bool isAfterCutoffTime(String dailyCutoffTime, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final parts = dailyCutoffTime.trim().split(':');
    final cutoffHour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 16) : 16;
    final cutoffMin = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final nowMinutes = current.hour * 60 + current.minute;
    final cutoffMinutes = cutoffHour * 60 + cutoffMin;
    return nowMinutes >= cutoffMinutes;
  }

  static BulkScheduleResult computeSchedule({
    Map<String, dynamic>? bulkMealSettings,
    int maxItemPrepDays = 0,
    DateTime? now,
    int maxDates = 10,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);

    final settings = bulkMealSettings ?? const <String, dynamic>{};
    final bool isEnabled = settings['enabled'] == true;
    final int defaultPrepDays =
        (settings['defaultPrepDays'] as num?)?.toInt() ?? 1;
    final String dailyCutoffTime =
        (settings['dailyCutoffTime'] ?? '16:00').toString();

    final rawWorkingDays = settings['workingDays'];
    final Set<String> workingDays = rawWorkingDays is List &&
            rawWorkingDays.isNotEmpty
        ? rawWorkingDays.map((e) => e.toString().trim().toLowerCase()).toSet()
        : _defaultWorkingDays.map((e) => e.toLowerCase()).toSet();

    final rawBlockedDates = settings['blockedDates'];
    final Set<String> blockedDates = rawBlockedDates is List
        ? rawBlockedDates.map((e) => e.toString().trim()).toSet()
        : <String>{};

    final rawWindows = settings['deliveryTimeWindows'];
    final List<BulkTimeWindow> timeWindows = [];
    if (rawWindows is List) {
      for (final item in rawWindows) {
        if (item is Map) {
          final window = BulkTimeWindow.fromMap(
            Map<String, dynamic>.from(item),
          );
          if (window.enabled && window.label.isNotEmpty) {
            timeWindows.add(window);
          }
        }
      }
    }

    final bool afterCutoff = isAfterCutoffTime(dailyCutoffTime, now: current);
    final int basePrepDays = max(defaultPrepDays, maxItemPrepDays);
    final int startOffset = basePrepDays + (afterCutoff ? 1 : 0);

    final List<BulkDeliveryDate> validDates = [];
    for (int offset = startOffset;
        offset < startOffset + 90 && validDates.length < maxDates;
        offset++) {
      final candidate = today.add(Duration(days: offset));
      final weekdayKey = _weekdayNames[candidate.weekday - 1].toLowerCase();
      final dateKey = toDateKey(candidate);

      if (!workingDays.contains(weekdayKey)) continue;
      if (blockedDates.contains(dateKey)) continue;

      validDates.add(
        BulkDeliveryDate(
          dateKey: dateKey,
          displayLabel: _formatDisplayLabel(candidate, today),
          date: candidate,
        ),
      );
    }

    return BulkScheduleResult(
      isEnabled: isEnabled,
      effectivePrepDays: basePrepDays,
      isAfterCutoff: afterCutoff,
      dailyCutoffTime: dailyCutoffTime,
      dates: validDates,
      timeWindows: timeWindows,
    );
  }

  static bool isDateStillValid({
    required String dateKey,
    Map<String, dynamic>? bulkMealSettings,
    int maxItemPrepDays = 0,
    DateTime? now,
  }) {
    final schedule = computeSchedule(
      bulkMealSettings: bulkMealSettings,
      maxItemPrepDays: maxItemPrepDays,
      now: now,
      maxDates: 30,
    );
    return schedule.dates.any((d) => d.dateKey == dateKey);
  }
}
