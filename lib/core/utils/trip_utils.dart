import 'package:intl/intl.dart';

import '../../models/trip.dart';

enum TripStatus { upcoming, ongoing, completed }

extension TripX on Trip {
  TripStatus get status {
    final now = DateTime.now();
    if (now.isBefore(startAt)) return TripStatus.upcoming;
    if (now.isAfter(endAt)) return TripStatus.completed;
    return TripStatus.ongoing;
  }

  /// Number of calendar days the trip touches (same-day trip = 1).
  int get durationDays {
    final s = DateTime(startAt.year, startAt.month, startAt.day);
    final e = DateTime(endAt.year, endAt.month, endAt.day);
    return e.difference(s).inDays + 1;
  }
}

String formatDateTime(DateTime d) => DateFormat('EEE, d MMM y · h:mm a').format(d);

String formatDateRange(DateTime a, DateTime b) {
  if (a.year == b.year) {
    return '${DateFormat('d MMM').format(a)} – ${DateFormat('d MMM y').format(b)}';
  }
  final f = DateFormat('d MMM y');
  return '${f.format(a)} – ${f.format(b)}';
}

/// "Sat, 19 Dec · 9:00 AM – 11:30 AM" (same day) or a full start → end range.
/// Returns null when neither time is set.
String? formatTimeRange(DateTime? start, DateTime? end) {
  if (start == null && end == null) return null;
  if (end == null) return formatDateTime(start!);
  if (start == null) return 'Until ${formatDateTime(end)}';

  final sameDay =
      start.year == end.year && start.month == end.month && start.day == end.day;
  if (sameDay) {
    return '${DateFormat('EEE, d MMM · h:mm a').format(start)} – ${DateFormat('h:mm a').format(end)}';
  }
  return '${formatDateTime(start)} → ${formatDateTime(end)}';
}
