import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/destination_service.dart';
import '../theme/app_theme.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _fullName = '';
  List<Map<String, dynamic>> _destinations = [];
  bool _isLoading = true;
  String? _destinationError;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _isLoading = true;
      _destinationError = null;
    });

    await Future.wait([
      _loadProfile(),
      _loadDestinations(),
    ]);

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AuthService.getUserProfile();
      if (mounted) {
        setState(() {
          final fullName = profile['full_name'] as String? ?? 'Traveler';
          _fullName = fullName.trim().isEmpty ? 'Traveler' : fullName.trim();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _fullName = 'Traveler';
        });
      }
    }
  }

  Future<void> _loadDestinations() async {
    try {
      final destinations = await DestinationService.fetchDestinations();
      if (mounted) {
        setState(() {
          _destinations = destinations;
          _destinationError = null;
        });
      }
    } catch (e) {
      debugPrint('HomePage destination load error: $e');
      if (mounted) {
        setState(() {
          _destinations = [];
          _destinationError = 'Failed to load destinations';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.place_rounded,
                                    color: AppColors.primary,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Want To Go',
                                    style: textTheme.headlineLarge?.copyWith(
                                      color: AppColors.primary,
                                      fontSize: 28,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'Hello, $_fullName!',
                                style: textTheme.headlineLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Where do you want to go next?',
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: () async {
                            await Navigator.pushNamed(context, '/profile');
                            if (mounted) _loadProfile();
                          },
                          icon: const Icon(Icons.person_outline_rounded),
                          tooltip: 'Profile',
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _DashboardCard(
                      isDark: isDark,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 44,
                            width: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withAlpha(28),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.travel_explore_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Start planning your next destination',
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pushNamed(
                                context,
                                '/add-destination',
                              ).then((_) {
                                if (mounted) _loadDestinations();
                              });
                            },
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Add Destination'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Upcoming Plans',
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DestinationList(
                      destinations: _destinations,
                      errorMessage: _destinationError,
                      isDark: isDark,
                      onDestinationTap: (destinationId) {
                        Navigator.pushNamed(
                          context,
                          '/destination-detail',
                          arguments: destinationId,
                        ).then((_) {
                          if (mounted) _loadDestinations();
                        });
                      },
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _DestinationList extends StatelessWidget {
  const _DestinationList({
    required this.destinations,
    required this.errorMessage,
    required this.isDark,
    required this.onDestinationTap,
  });

  final List<Map<String, dynamic>> destinations;
  final String? errorMessage;
  final bool isDark;
  final ValueChanged<String> onDestinationTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (errorMessage != null) {
      return _DashboardCard(
        isDark: isDark,
        child: Text(
          errorMessage!,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.error,
          ),
        ),
      );
    }

    if (destinations.isEmpty) {
      return _DashboardCard(
        isDark: isDark,
        child: Column(
          children: [
            Icon(
              Icons.event_note_outlined,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              size: 36,
            ),
            const SizedBox(height: 12),
            Text(
              'No destination plans yet',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (var index = 0; index < destinations.length; index++) ...[
          _DestinationCard(
            destination: destinations[index],
            isDark: isDark,
            onTap: onDestinationTap,
          ),
          if (index != destinations.length - 1) const SizedBox(height: 12),
        ],
      ],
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
    final status = destination['status'] as String? ?? '-';
    final rating = _parseRating(destination['rating']);

    return InkWell(
      onTap: () => onTap(destination['id'].toString()),
      borderRadius: BorderRadius.circular(20),
      child: _DashboardCard(
        isDark: isDark,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              placeName,
              style: textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    address,
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  color: AppColors.primary,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visitDate,
                        style: textTheme.bodyMedium,
                      ),
                      if (visitTime != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          visitTime,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(28),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    status,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (status == 'completed' && rating != null) ...[
              const SizedBox(height: 10),
              _RatingStars(value: rating),
            ],
          ],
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

  int? _parseRating(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}

class _RatingStars extends StatelessWidget {
  const _RatingStars({
    required this.value,
  });

  final int value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 1; index <= 5; index++)
          Icon(
            index <= value ? Icons.star_rounded : Icons.star_border_rounded,
            color: AppColors.primary,
            size: 20,
          ),
      ],
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.child,
    required this.isDark,
  });

  final Widget child;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: child,
    );
  }
}
