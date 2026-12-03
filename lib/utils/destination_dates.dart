/// Shared date helpers for destination maps returned by DestinationService.
library;

/// Returns the visit moment of a destination, preferring `visit_datetime`
/// (converted to local time) and falling back to the date-only `visit_date`.
DateTime? parseVisitDateTime(Map<String, dynamic> destination) {
  final rawDateTime = destination['visit_datetime'];
  if (rawDateTime != null) {
    return DateTime.tryParse(rawDateTime.toString())?.toLocal();
  }
  final rawDate = destination['visit_date'];
  if (rawDate != null) return DateTime.tryParse(rawDate.toString());
  return null;
}

/// Whether the destination has an explicit visit time (not just a date).
bool hasVisitTime(Map<String, dynamic> destination) =>
    destination['visit_datetime'] != null;

/// Strips the time component so dates can be used as map keys.
DateTime dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

/// True when a planned trip starts within the next 24 hours (and hasn't passed).
bool isStartingSoon(Map<String, dynamic> destination, {DateTime? now}) {
  if (destination['status'] == 'completed') return false;
  final visit = parseVisitDateTime(destination);
  if (visit == null) return false;
  final current = now ?? DateTime.now();
  if (!hasVisitTime(destination)) {
    final today = dayKey(current);
    final day = dayKey(visit);
    return day == today || day == today.add(const Duration(days: 1));
  }
  final diff = visit.difference(current);
  return !diff.isNegative && diff <= const Duration(hours: 24);
}
