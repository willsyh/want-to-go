import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../services/destination_service.dart';
import '../theme/app_theme.dart';
import 'destination_detail_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  Map<DateTime, List<Map<String, dynamic>>> _eventsByDay = {};
  bool _isLoading = true;
  String? _errorMessage;

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = _dayKey(DateTime.now());

  @override
  void initState() {
    super.initState();
    _loadDestinations();
  }

  static DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime? _parseVisitDateTime(Map<String, dynamic> destination) {
    final rawDateTime = destination['visit_datetime'];
    if (rawDateTime != null) {
      return DateTime.tryParse(rawDateTime.toString())?.toLocal();
    }
    final rawDate = destination['visit_date'];
    if (rawDate != null) return DateTime.tryParse(rawDate.toString());
    return null;
  }

  Future<void> _loadDestinations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final all = await DestinationService.fetchDestinations();
      final grouped = <DateTime, List<Map<String, dynamic>>>{};
      for (final d in all) {
        final dt = _parseVisitDateTime(d);
        if (dt == null) continue;
        grouped.putIfAbsent(_dayKey(dt), () => []).add(d);
      }
      for (final list in grouped.values) {
        list.sort((a, b) {
          final da = _parseVisitDateTime(a)!;
          final db = _parseVisitDateTime(b)!;
          return da.compareTo(db);
        });
      }
      if (!mounted) return;
      setState(() {
        _eventsByDay = grouped;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat destinasi.';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _eventsFor(DateTime day) =>
      _eventsByDay[_dayKey(day)] ?? const [];

  void _openDetail(String id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DestinationDetailPage(destinationId: id),
      ),
    ).then((_) => _loadDestinations());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final selectedEvents = _eventsFor(_selectedDay);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender Perjalanan'),
      ),
      body: _errorMessage != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_errorMessage!, style: textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadDestinations,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadDestinations,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  TableCalendar<Map<String, dynamic>>(
                    firstDay: DateTime(DateTime.now().year - 5),
                    lastDay: DateTime(DateTime.now().year + 6),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    availableCalendarFormats: const {
                      CalendarFormat.month: 'Month',
                      CalendarFormat.twoWeeks: '2 weeks',
                      CalendarFormat.week: 'Week',
                    },
                    eventLoader: _eventsFor,
                    selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
                    onDaySelected: (selected, focused) {
                      setState(() {
                        _selectedDay = _dayKey(selected);
                        _focusedDay = focused;
                      });
                    },
                    onFormatChanged: (format) =>
                        setState(() => _calendarFormat = format),
                    onPageChanged: (focused) => _focusedDay = focused,
                    headerStyle: HeaderStyle(
                      titleCentered: true,
                      titleTextStyle: textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                      formatButtonTextStyle:
                          const TextStyle(color: AppColors.primary),
                      formatButtonDecoration: BoxDecoration(
                        border: Border.all(color: AppColors.primary),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leftChevronIcon:
                          Icon(Icons.chevron_left_rounded, color: textPrimary),
                      rightChevronIcon:
                          Icon(Icons.chevron_right_rounded, color: textPrimary),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: TextStyle(color: textSecondary),
                      weekendStyle: TextStyle(color: textSecondary),
                    ),
                    calendarStyle: CalendarStyle(
                      outsideDaysVisible: false,
                      defaultTextStyle: TextStyle(color: textPrimary),
                      weekendTextStyle: TextStyle(color: textPrimary),
                      todayDecoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(60),
                        shape: BoxShape.circle,
                      ),
                      todayTextStyle: TextStyle(
                        color: textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      selectedDecoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: const BoxDecoration(
                        color: AppColors.primaryPressed,
                        shape: BoxShape.circle,
                      ),
                      markersMaxCount: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    DateFormat('EEEE, d MMMM yyyy').format(_selectedDay),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (selectedEvents.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Tidak ada rencana perjalanan di tanggal ini',
                          style: textTheme.bodyMedium
                              ?.copyWith(color: textSecondary),
                        ),
                      ),
                    )
                  else
                    ...selectedEvents.map(
                      (d) => _CalendarEventTile(
                        destination: d,
                        visitDateTime: _parseVisitDateTime(d),
                        isDark: isDark,
                        onTap: () {
                          final id = d['id']?.toString();
                          if (id != null) _openDetail(id);
                        },
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _CalendarEventTile extends StatelessWidget {
  const _CalendarEventTile({
    required this.destination,
    required this.visitDateTime,
    required this.isDark,
    required this.onTap,
  });

  final Map<String, dynamic> destination;
  final DateTime? visitDateTime;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = destination['status'] as String? ?? 'planned';
    final isCompleted = status == 'completed';
    final statusColor = isCompleted ? AppColors.success : AppColors.primary;
    final hasTime = destination['visit_datetime'] != null;
    final address = destination['address']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                width: 0.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(28),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    hasTime && visitDateTime != null
                        ? DateFormat('HH:mm').format(visitDateTime!)
                        : '--:--',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        destination['place_name']?.toString() ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (address.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isCompleted ? 'Completed' : 'Planned',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
