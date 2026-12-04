import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/destination_service.dart';
import '../theme/app_theme.dart';
import '../utils/destination_dates.dart';
import 'destination_detail_page.dart';

enum _StatusFilter { all, planned, completed }

class _MapPoint {
  const _MapPoint(this.destination, this.position);

  final Map<String, dynamic> destination;
  final LatLng position;

  bool get isCompleted => destination['status'] == 'completed';
  String get id => destination['id']?.toString() ?? '';
}

/// Shows every destination that has coordinates on an OpenStreetMap map.
class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  static const _indonesia = LatLng(-2.5, 118);

  final _mapController = MapController();
  List<_MapPoint> _points = [];
  int _withoutLocation = 0;
  bool _isLoading = true;
  String? _errorMessage;
  _StatusFilter _filter = _StatusFilter.all;
  _MapPoint? _selected;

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
      final points = <_MapPoint>[];
      var missing = 0;
      for (final d in all) {
        final lat = double.tryParse(d['latitude']?.toString() ?? '');
        final lng = double.tryParse(d['longitude']?.toString() ?? '');
        if (lat == null || lng == null) {
          missing++;
          continue;
        }
        points.add(_MapPoint(d, LatLng(lat, lng)));
      }
      if (!mounted) return;
      setState(() {
        _points = points;
        _withoutLocation = missing;
        _isLoading = false;
        _selected = null;
      });
    } catch (e) {
      debugPrint('MapPage load error: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat destinasi.';
        _isLoading = false;
      });
    }
  }

  List<_MapPoint> get _visiblePoints => switch (_filter) {
        _StatusFilter.all => _points,
        _StatusFilter.planned => _points.where((p) => !p.isCompleted).toList(),
        _StatusFilter.completed => _points.where((p) => p.isCompleted).toList(),
      };

  CameraFit? _fitFor(List<_MapPoint> points) {
    if (points.isEmpty) return null;
    return CameraFit.coordinates(
      coordinates: points.map((p) => p.position).toList(),
      padding: const EdgeInsets.fromLTRB(48, 120, 48, 200),
      maxZoom: 14,
    );
  }

  void _setFilter(_StatusFilter filter) {
    setState(() {
      _filter = filter;
      _selected = null;
    });
    final fit = _fitFor(_visiblePoints);
    if (fit != null) _mapController.fitCamera(fit);
  }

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

    Widget body;
    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_errorMessage != null) {
      body = Center(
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
      );
    } else {
      final visible = _visiblePoints;
      body = Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _indonesia,
              initialZoom: 4.5,
              initialCameraFit: _fitFor(visible),
              minZoom: 2,
              maxZoom: 18,
              onTap: (_, __) => setState(() => _selected = null),
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.wanttogo.wanttogo',
              ),
              MarkerLayer(
                markers: visible.map((p) {
                  final selected = identical(p, _selected);
                  return Marker(
                    point: p.position,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: GestureDetector(
                      onTap: () => setState(() => _selected = p),
                      child: AnimatedScale(
                        scale: selected ? 1.25 : 1,
                        duration: const Duration(milliseconds: 150),
                        alignment: Alignment.bottomCenter,
                        child: Icon(
                          Icons.location_on_rounded,
                          size: 44,
                          color: p.isCompleted
                              ? AppColors.success
                              : AppColors.primary,
                          shadows: const [
                            Shadow(color: Colors.black45, blurRadius: 6),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              SimpleAttributionLayer(
                alignment: Alignment.bottomLeft,
                builder: (context) => GestureDetector(
                  onTap: () => launchUrl(
                    Uri.parse('https://openstreetmap.org/copyright'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),

          // Filter chips + info
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [
                      for (final f in _StatusFilter.values) ...[
                        _FilterChip(
                          label: switch (f) {
                            _StatusFilter.all => 'Semua',
                            _StatusFilter.planned => 'Planned',
                            _StatusFilter.completed => 'Completed',
                          },
                          count: switch (f) {
                            _StatusFilter.all => _points.length,
                            _StatusFilter.planned =>
                              _points.where((p) => !p.isCompleted).length,
                            _StatusFilter.completed =>
                              _points.where((p) => p.isCompleted).length,
                          },
                          dotColor: switch (f) {
                            _StatusFilter.all => null,
                            _StatusFilter.planned => AppColors.primary,
                            _StatusFilter.completed => AppColors.success,
                          },
                          selected: _filter == f,
                          isDark: isDark,
                          onTap: () => _setFilter(f),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                if (_withoutLocation > 0) ...[
                  const SizedBox(height: 8),
                  _InfoPill(
                    text: '$_withoutLocation destinasi tanpa lokasi '
                        'tidak ditampilkan di peta',
                    isDark: isDark,
                  ),
                ],
                if (_points.isEmpty) ...[
                  const SizedBox(height: 8),
                  _InfoPill(
                    text: 'Belum ada destinasi dengan lokasi. Pilih tempat '
                        'dari pencarian saat menambah destinasi.',
                    isDark: isDark,
                  ),
                ],
              ],
            ),
          ),

          // Selected destination card
          if (_selected case final selected?)
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: _SelectedCard(
                point: selected,
                isDark: isDark,
                onOpen: () => _openDetail(selected.id),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Destinasi'),
        actions: [
          if (!_isLoading && _points.isNotEmpty)
            IconButton(
              tooltip: 'Tampilkan semua',
              icon: const Icon(Icons.fit_screen_rounded),
              onPressed: () {
                final fit = _fitFor(_visiblePoints);
                if (fit != null) _mapController.fitCamera(fit);
              },
            ),
        ],
      ),
      body: body,
    );
  }
}

/// Pill-shaped filter button with strong contrast in both themes:
/// selected = white text on primary blue, unselected = theme text on surface.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.isDark,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final int count;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? Colors.white
        : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight);
    final bg = selected
        ? AppColors.primary
        : (isDark ? AppColors.surfaceDark : AppColors.backgroundLight);

    return Material(
      color: bg,
      elevation: 3,
      shadowColor: Colors.black54,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(color: fg, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withAlpha(60)
                      : AppColors.primary.withAlpha(36),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.text, required this.isDark});

  final String text;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 2,
      color: isDark ? AppColors.surfaceDark : AppColors.backgroundLight,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(text, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  const _SelectedCard({
    required this.point,
    required this.isDark,
    required this.onOpen,
  });

  final _MapPoint point;
  final bool isDark;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final d = point.destination;
    final visit = parseVisitDateTime(d);
    final statusColor =
        point.isCompleted ? AppColors.success : AppColors.primary;
    final when = visit == null
        ? 'Tanggal belum diatur'
        : DateFormat(hasVisitTime(d) ? 'd MMM yyyy, HH:mm' : 'd MMM yyyy')
            .format(visit);

    return Material(
      elevation: 6,
      color: isDark ? AppColors.surfaceDark : AppColors.backgroundLight,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(36),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  point.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.flight_takeoff_rounded,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      d['place_name']?.toString() ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$when · ${point.isCompleted ? 'Completed' : 'Planned'}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
