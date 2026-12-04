import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../services/auth_service.dart';
import '../services/destination_service.dart';
import '../theme/app_theme.dart';
import '../utils/destination_dates.dart';
import 'add_destination_page.dart';
import 'destination_detail_page.dart';

const _soonColor = Color(0xFFF59E0B); // amber

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  Map<DateTime, List<Map<String, dynamic>>> _eventsByDay = {};
  bool _isLoading = true;
  bool _isMale = false;
  String? _errorMessage;

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = dayKey(DateTime.now());

  @override
  void initState() {
    super.initState();
    _loadDestinations();
  }

  Future<void> _loadDestinations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        DestinationService.fetchDestinations(),
        AuthService.getUserProfile(),
      ]);
      final all = results[0] as List<Map<String, dynamic>>;
      final profile = results[1] as Map<String, dynamic>;

      final grouped = <DateTime, List<Map<String, dynamic>>>{};
      for (final d in all) {
        final dt = parseVisitDateTime(d);
        if (dt == null) continue;
        grouped.putIfAbsent(dayKey(dt), () => []).add(d);
      }
      for (final list in grouped.values) {
        list.sort(
          (a, b) => parseVisitDateTime(a)!.compareTo(parseVisitDateTime(b)!),
        );
      }
      if (!mounted) return;
      setState(() {
        _eventsByDay = grouped;
        _isMale = (profile['gender'] as String?)?.toLowerCase() == 'male';
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('CalendarPage load error: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat destinasi.';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _eventsFor(DateTime day) =>
      _eventsByDay[dayKey(day)] ?? const [];

  bool get _canAddOnSelectedDay =>
      !_selectedDay.isBefore(dayKey(DateTime.now()));

  void _openDetail(String id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DestinationDetailPage(destinationId: id),
      ),
    ).then((_) => _loadDestinations());
  }

  Future<void> _addOnSelectedDay() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddDestinationPage(initialDate: _selectedDay),
      ),
    );
    if (mounted && created == true) _loadDestinations();
  }

  _MonthSummary _summaryFor(DateTime month) {
    var planned = 0;
    var completed = 0;
    num budget = 0;
    _eventsByDay.forEach((day, list) {
      if (day.year != month.year || day.month != month.month) return;
      for (final d in list) {
        if (d['status'] == 'completed') {
          completed++;
        } else {
          planned++;
        }
        final b = d['budget'];
        if (b is num) budget += b;
      }
    });
    return _MonthSummary(planned: planned, completed: completed, budget: budget);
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
      floatingActionButton: _canAddOnSelectedDay && _errorMessage == null
          ? FloatingActionButton(
              onPressed: _addOnSelectedDay,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              tooltip: 'Tambah rencana di tanggal ini',
              child: const Icon(Icons.add_rounded, size: 28),
            )
          : null,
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  TableCalendar<Map<String, dynamic>>(
                    firstDay: DateTime(DateTime.now().year - 5),
                    lastDay: DateTime(DateTime.now().year + 6),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    // Taller rows + smaller day circles leave room for the
                    // event dots underneath, so they stay visible on the
                    // selected/today circle.
                    rowHeight: 58,
                    availableCalendarFormats: const {
                      CalendarFormat.month: 'Month',
                      CalendarFormat.twoWeeks: '2 weeks',
                      CalendarFormat.week: 'Week',
                    },
                    eventLoader: _eventsFor,
                    selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
                    onDaySelected: (selected, focused) {
                      setState(() {
                        _selectedDay = dayKey(selected);
                        _focusedDay = focused;
                      });
                    },
                    onFormatChanged: (format) =>
                        setState(() => _calendarFormat = format),
                    onPageChanged: (focused) =>
                        setState(() => _focusedDay = focused),
                    calendarBuilders: CalendarBuilders(
                      markerBuilder: (context, day, events) {
                        if (events.isEmpty) return null;
                        return Positioned(
                          bottom: 2,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: events.take(3).map((d) {
                              final done = d['status'] == 'completed';
                              return Container(
                                width: 6,
                                height: 6,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  color: done
                                      ? AppColors.success
                                      : AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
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
                      cellMargin: const EdgeInsets.fromLTRB(9, 6, 9, 12),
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
                    ),
                  ),
                  const SizedBox(height: 8),
                  const _MarkerLegend(),
                  const SizedBox(height: 16),
                  if (!_isLoading)
                    _MonthSummaryCard(
                      month: _focusedDay,
                      summary: _summaryFor(_focusedDay),
                      showBudget: _isMale,
                      isDark: isDark,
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
                      child: Column(
                        children: [
                          Text(
                            'Tidak ada rencana perjalanan di tanggal ini',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium
                                ?.copyWith(color: textSecondary),
                          ),
                          if (_canAddOnSelectedDay) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _addOnSelectedDay,
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Tambah rencana'),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    ...selectedEvents.map(
                      (d) => _CalendarEventTile(
                        destination: d,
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

class _MonthSummary {
  const _MonthSummary({
    required this.planned,
    required this.completed,
    required this.budget,
  });

  final int planned;
  final int completed;
  final num budget;

  int get total => planned + completed;
}

class _MarkerLegend extends StatelessWidget {
  const _MarkerLegend();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    Widget dot(Color c) => Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        dot(AppColors.primary),
        const SizedBox(width: 6),
        Text('Planned', style: style),
        const SizedBox(width: 16),
        dot(AppColors.success),
        const SizedBox(width: 6),
        Text('Completed', style: style),
      ],
    );
  }
}

class _MonthSummaryCard extends StatelessWidget {
  const _MonthSummaryCard({
    required this.month,
    required this.summary,
    required this.showBudget,
    required this.isDark,
  });

  final DateTime month;
  final _MonthSummary summary;
  final bool showBudget;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final budgetText =
        'Rp ${NumberFormat.decimalPattern('id_ID').format(summary.budget)}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(isDark ? 36 : 20),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan ${DateFormat('MMMM yyyy').format(month)}',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _SummaryStat(label: 'Perjalanan', value: '${summary.total}'),
              _SummaryStat(label: 'Planned', value: '${summary.planned}'),
              _SummaryStat(label: 'Completed', value: '${summary.completed}'),
            ],
          ),
          if (showBudget) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text('Total budget: ', style: textTheme.bodyMedium),
                Expanded(
                  child: Text(
                    budgetText,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          Text(label, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _CalendarEventTile extends StatelessWidget {
  const _CalendarEventTile({
    required this.destination,
    required this.isDark,
    required this.onTap,
  });

  final Map<String, dynamic> destination;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = destination['status'] as String? ?? 'planned';
    final isCompleted = status == 'completed';
    final statusColor = isCompleted ? AppColors.success : AppColors.primary;
    final visitDateTime = parseVisitDateTime(destination);
    final address = destination['address']?.toString() ?? '';
    final soon = isStartingSoon(destination);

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
                color: soon
                    ? _soonColor
                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
                width: soon ? 1.2 : 0.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(28),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    hasVisitTime(destination) && visitDateTime != null
                        ? DateFormat('HH:mm').format(visitDateTime)
                        : '--:--',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: statusColor,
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _Chip(
                      text: isCompleted ? 'Completed' : 'Planned',
                      color: statusColor,
                    ),
                    if (soon) ...[
                      const SizedBox(height: 4),
                      const _Chip(text: 'Segera', color: _soonColor),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
