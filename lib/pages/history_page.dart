import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/destination_service.dart';
import '../theme/app_theme.dart';
import 'destination_detail_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, dynamic>> _destinations = [];
  bool _isLoading = true;
  String? _errorMessage;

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
      final all = await DestinationService.fetchDestinations();
      if (mounted) {
        setState(() {
          _destinations =
              all.where((d) => d['status'] == 'completed').toList();
          _errorMessage = null;
        });
      }
    } catch (e) {
      debugPrint('History destination load error: $e');
      if (mounted) {
        setState(() {
          _destinations = [];
          _errorMessage = 'Failed to load history';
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

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadDestinations,
                child: CustomScrollView(
                  slivers: [
                    // ── Header ──────────────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding:
                            const EdgeInsets.fromLTRB(24, 28, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Memories',
                              style: textTheme.headlineLarge
                                  ?.copyWith(fontSize: 28),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your completed journeys',
                              style: textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Error ────────────────────────────────────────────────
                    if (_errorMessage != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            _errorMessage!,
                            style: textTheme.bodyMedium?.copyWith(
                              color:
                                  Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),

                    // ── Empty state ──────────────────────────────────────────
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
                                Icons.photo_album_outlined,
                                size: 64,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No memories yet',
                                textAlign: TextAlign.center,
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Complete a destination to see it here',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),

                    // ── Cards ────────────────────────────────────────────────
                    SliverPadding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 24),
                      sliver: SliverList.builder(
                        itemCount: _destinations.length,
                        itemBuilder: (context, index) {
                          final destination = _destinations[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _HistoryCard(
                              destination: destination,
                              isDark: isDark,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DestinationDetailPage(
                                      destinationId: destination['id'],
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

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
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
    final placeName = destination['place_name'] as String? ?? 'Untitled';
    final address = destination['address'] as String? ?? '-';
    final completedAt = _parseDateTime(destination['completed_at']);
    final photoUrl = destination['completed_photo_url'] as String?;
    final completedNote = _getCompletedNote(destination);
    final rating = _parseRating(destination['rating']);
    final hasPhoto =
        photoUrl != null && photoUrl.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo thumbnail
              if (hasPhoto)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: Image.network(
                    photoUrl!,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              // Card content
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Place name
                    Text(
                      placeName,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Completion date + rating
                    Row(
                      children: [
                        if (completedAt != null) ...[
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.success,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            DateFormat('d MMMM yyyy').format(completedAt),
                            style: textTheme.bodyMedium,
                          ),
                        ],
                        const Spacer(),
                        if (rating != null)
                          _CompactRatingStars(value: rating),
                      ],
                    ),
                    // Note
                    if (completedNote != null &&
                        completedNote.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        completedNote,
                        style: textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  DateTime? _parseDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  String? _getCompletedNote(Map<String, dynamic> destination) {
    final note = destination['completed_note'];
    if (note == null) return null;
    final s = note.toString();
    return s.trim().isEmpty ? null : s;
  }

  int? _parseRating(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}

class _CompactRatingStars extends StatelessWidget {
  const _CompactRatingStars({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= value ? Icons.star_rounded : Icons.star_border_rounded,
            color: AppColors.primary,
            size: 16,
          ),
      ],
    );
  }
}
