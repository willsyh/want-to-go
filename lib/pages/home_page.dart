import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/destination_service.dart';
import '../theme/app_theme.dart';
import '../utils/destination_dates.dart';
import 'calendar_page.dart';
import 'map_page.dart';
import 'destination_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> _destinations = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _firstName = '';

  @override
  void initState() {
    super.initState();
    _loadDestinations();
  }

  /// Public entry-point so parent widgets can trigger a refresh.
  void refresh() => _loadDestinations();

  void _openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    ).then((_) => _loadDestinations());
  }

  /// The nearest planned trip that hasn't passed yet (date-only trips count
  /// for the whole day).
  Map<String, dynamic>? get _nextTrip {
    final now = DateTime.now();
    final today = dayKey(now);
    Map<String, dynamic>? best;
    DateTime? bestAt;
    for (final d in _destinations) {
      final at = parseVisitDateTime(d);
      if (at == null) continue;
      final upcoming =
          hasVisitTime(d) ? !at.isBefore(now) : !dayKey(at).isBefore(today);
      if (!upcoming) continue;
      if (bestAt == null || at.isBefore(bestAt)) {
        best = d;
        bestAt = at;
      }
    }
    return best;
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

      if (mounted) {
        final all = results[0] as List<Map<String, dynamic>>;
        final profile = results[1] as Map<String, dynamic>;
        final planned = all.where((d) => d['status'] == 'planned').toList();
        final fullName =
            (profile['full_name'] as String?)?.trim() ?? 'Traveler';
        final firstName =
            fullName.isEmpty ? 'Traveler' : fullName.split(' ').first;

        debugPrint(
          'HomePage: loaded ${planned.length} planned destination(s)',
        );

        setState(() {
          _destinations = planned;
          _firstName = firstName;
          _errorMessage = null;
        });
      }
    } catch (e) {
      debugPrint('HomePage destination load error: $e');
      if (mounted) {
        setState(() {
          _destinations = [];
          _errorMessage = 'Failed to load destinations';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = _destinations.length;

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadDestinations,
                child: CustomScrollView(
                  slivers: [
                    // ── Header ───────────────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hello, $_firstName 👋',
                                        style: textTheme.headlineLarge
                                            ?.copyWith(fontSize: 26),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Where do you want to go next?',
                                        style: textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                _HeaderIconButton(
                                  icon: Icons.map_rounded,
                                  tooltip: 'Peta destinasi',
                                  onTap: () => _openPage(const MapPage()),
                                ),
                                const SizedBox(width: 8),
                                _HeaderIconButton(
                                  icon: Icons.calendar_month_rounded,
                                  tooltip: 'Kalender perjalanan',
                                  onTap: () => _openPage(const CalendarPage()),
                                ),
                              ],
                            ),
                            if (_nextTrip case final next?) ...[
                              const SizedBox(height: 20),
                              _CountdownCard(
                                destination: next,
                                isDark: isDark,
                                onTap: () {
                                  final id = next['id']?.toString();
                                  if (id == null) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => DestinationDetailPage(
                                        destinationId: id,
                                      ),
                                    ),
                                  ).then((_) => _loadDestinations());
                                },
                              ),
                            ],
                            const SizedBox(height: 28),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  'Upcoming Plans',
                                  style: textTheme.titleMedium?.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                if (!_isLoading && _errorMessage == null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withAlpha(28),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '$count ${count == 1 ? 'destination' : 'destinations'}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),

                    // ── Error ─────────────────────────────────────────────────
                    if (_errorMessage != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            _errorMessage!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),

                    // ── Empty state ───────────────────────────────────────────
                    if (_destinations.isEmpty && _errorMessage == null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 56,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.map_outlined,
                                size: 64,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No upcoming plans yet',
                                textAlign: TextAlign.center,
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tap + to add your first destination',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),

                    // ── Cards ─────────────────────────────────────────────────
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                      sliver: SliverList.builder(
                        itemCount: _destinations.length,
                        itemBuilder: (context, index) {
                          final destination = _destinations[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _DestinationCard(
                              destination: destination,
                              isDark: isDark,
                              onTap: (id) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DestinationDetailPage(
                                      destinationId: id,
                                    ),
                                  ),
                                ).then((_) => _loadDestinations());
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.destination,
    required this.isDark,
    required this.onTap,
  });

  final Map<String, dynamic> destination;
  final bool isDark;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final placeName = destination['place_name'] as String? ?? 'Untitled';
    final address = destination['address'] as String? ?? '-';
    final visitDateTime = _parseVisitDateTime(destination);
    final visitDate = visitDateTime == null
        ? destination['visit_date']?.toString() ?? '-'
        : DateFormat('d MMMM yyyy').format(visitDateTime);
    final visitTime = visitDateTime == null
        ? null
        : DateFormat('hh:mm a').format(visitDateTime);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => onTap(destination['id'].toString()),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Place name + status chip
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      placeName,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(28),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'planned',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Address
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      address,
                      style: textTheme.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Date + time
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    color: AppColors.primary,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(visitDate, style: textTheme.bodyMedium),
                  if (visitTime != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      visitTime,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  DateTime? _parseVisitDateTime(Map<String, dynamic> destination) {
    final rawDateTime = destination['visit_datetime'];
    if (rawDateTime != null) {
      return DateTime.tryParse(rawDateTime.toString())?.toLocal();
    }
    final rawDate = destination['visit_date'];
    if (rawDate != null) {
      return DateTime.tryParse(rawDate.toString());
    }
    return null;
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({
    required this.destination,
    required this.isDark,
    required this.onTap,
  });

  static const _soonColor = Color(0xFFF59E0B); // amber

  final Map<String, dynamic> destination;
  final bool isDark;
  final VoidCallback onTap;

  String _countdownLabel(DateTime at, bool withTime, DateTime now) {
    final days = dayKey(at).difference(dayKey(now)).inDays;
    if (withTime) {
      final diff = at.difference(now);
      if (diff < const Duration(hours: 1)) return 'Kurang dari 1 jam lagi';
      if (diff < const Duration(hours: 24)) {
        return '${diff.inHours} jam lagi';
      }
    }
    if (days <= 0) return 'Hari ini!';
    if (days == 1) return 'Besok';
    return '$days hari lagi';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final at = parseVisitDateTime(destination)!;
    final withTime = hasVisitTime(destination);
    final soon = isStartingSoon(destination, now: now);
    final accent = soon ? _soonColor : AppColors.primary;
    final when = withTime
        ? DateFormat('d MMM yyyy, HH:mm').format(at)
        : DateFormat('d MMM yyyy').format(at);
    final placeName = destination['place_name']?.toString() ?? '-';

    return Material(
      color: accent.withAlpha(isDark ? 40 : 24),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  soon
                      ? Icons.notifications_active_rounded
                      : Icons.flight_takeoff_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (soon)
                      Text(
                        'Jangan lupa! Perjalananmu segera dimulai',
                        style: textTheme.bodySmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      _countdownLabel(at, withTime, now),
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$placeName · $when',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.primary.withAlpha(28),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
        ),
      ),
    );
  }
}
