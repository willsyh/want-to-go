import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../services/destination_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../utils/trip_share.dart';
import '../widgets/place_search_field.dart';

class DestinationDetailPage extends StatefulWidget {
  const DestinationDetailPage({
    super.key,
    required this.destinationId,
  });

  final String destinationId;

  @override
  State<DestinationDetailPage> createState() => _DestinationDetailPageState();
}

class _DestinationDetailPageState extends State<DestinationDetailPage> {
  final _imagePicker = ImagePicker();

  Map<String, dynamic>? _destination;
  List<Map<String, dynamic>> _activities = [];
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isMale = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await AuthService.getUserProfile();
      final destination = await DestinationService.fetchDestinationById(
        widget.destinationId,
      );
      final activities = await DestinationService.fetchActivities(
        destinationId: widget.destinationId,
      );

      if (mounted) {
        setState(() {
          final gender = (profile['gender'] as String?)?.toLowerCase();
          _isMale = gender == 'male';
          _destination = destination;
          _activities = activities;
          _isLoading = false;
        });
      }
    } catch (error, stackTrace) {
      debugPrint('Destination detail load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load destination detail';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleActivity(int index, bool isCompleted) async {
    if (_isCompleted) return;

    final activity = _activities[index];
    final previousValue = activity['is_completed'] == true;

    setState(() {
      _activities[index] = {
        ...activity,
        'is_completed': isCompleted,
      };
    });

    try {
      await DestinationService.updateActivityCompletion(
        activityId: activity['id'].toString(),
        isCompleted: isCompleted,
      );
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase error while updating activity: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      if (mounted) {
        setState(() {
          _activities[index] = {
            ...activity,
            'is_completed': previousValue,
          };
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update item: ${error.message}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Error while updating activity: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _activities[index] = {
            ...activity,
            'is_completed': previousValue,
          };
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update item: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _editPlan() async {
    final destination = _destination;
    if (destination == null || _isCompleted) return;

    final update = await showModalBottomSheet<_EditPlanData>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _EditPlanSheet(
          destination: destination,
          activities: _activities,
          showBudget: _isMale,
        );
      },
    );

    if (update == null) return;

    setState(() => _isSaving = true);

    try {
      await DestinationService.updateDestinationPlan(
        destinationId: widget.destinationId,
        placeName: update.placeName,
        address: update.address,
        placeId: update.placeId,
        latitude: update.latitude,
        longitude: update.longitude,
        visitDateTime: update.visitDateTime,
        memo: update.memo.trim().isEmpty ? null : update.memo.trim(),
        budget: update.budget,
      );
      await DestinationService.syncActivities(
        destinationId: widget.destinationId,
        activities: update.activities,
        deletedActivityIds: update.deletedActivityIds,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Destination updated'),
            backgroundColor: AppColors.success,
          ),
        );
      }
      await _loadDetail();
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase error while updating destination: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update destination: ${error.message}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Error while updating destination: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update destination: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _completeDestination() async {
    final moment = await showModalBottomSheet<_MomentCompletedData>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _MomentCompletedSheet(imagePicker: _imagePicker);
      },
    );

    if (moment == null) return;

    setState(() => _isSaving = true);

    try {
      String? photoUrl;
      var photoUploadFailed = false;
      final photo = moment.photo;
      if (photo != null) {
        try {
          final bytes = await photo.readAsBytes();
          photoUrl = await DestinationService.uploadCompletedPhoto(
            destinationId: widget.destinationId,
            bytes: bytes,
          );
        } on StorageException catch (error) {
          photoUploadFailed = true;
          debugPrint(
            'Storage error while uploading completed photo: '
            'message=${error.message}, statusCode=${error.statusCode}',
          );
        } catch (error, stackTrace) {
          photoUploadFailed = true;
          debugPrint('Error while uploading completed photo: $error');
          debugPrintStack(stackTrace: stackTrace);
        }
      }

      await DestinationService.completeDestination(
        destinationId: widget.destinationId,
        completedNote: moment.note.trim().isEmpty ? null : moment.note.trim(),
        completedPhotoUrl: photoUrl,
        rating: moment.rating,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              photoUploadFailed
                  ? 'Destination completed, but photo upload failed.'
                  : 'Destination marked as completed',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
      await _loadDetail();
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase error while completing destination: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to complete destination: ${error.message}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Error while completing destination: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to complete destination: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  bool get _canMarkCompleted {
    final destination = _destination;
    return destination != null && destination['status'] != 'completed';
  }

  bool get _isCompleted => _destination?['status'] == 'completed';

  bool get _canDelete => !_isCompleted && _destination != null;

  Future<void> _deleteDestination() async {
    // Show confirmation dialog.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Destination?'),
        content: const Text(
          'This action will permanently delete this destination '
          'and its things to do.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);

    try {
      await DestinationService.deleteDestination(
        destinationId: widget.destinationId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Destination deleted'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase error while deleting destination: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete destination: ${error.message}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Error while deleting destination: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete destination: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = _destination;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Destination Detail'),
        actions: [
          if (destination != null)
            Builder(
              builder: (buttonContext) => IconButton(
                tooltip: 'Bagikan',
                icon: const Icon(Icons.share_rounded),
                onPressed: () => shareTrip(
                  buttonContext,
                  destination,
                  activities: _activities,
                  includeBudget: _isMale,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Center(child: Text(_errorMessage!))
                : destination == null
                    ? const Center(child: Text('Destination not found'))
                    : RefreshIndicator(
                        onRefresh: _loadDetail,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                          children: [
                            _DestinationSummary(
                              destination: destination,
                              showBudget: _isMale,
                            ),
                            if (destination['status'] == 'completed') ...[
                              const SizedBox(height: 20),
                              _CompletedMemorySection(
                                destination: destination,
                              ),
                            ],
                            const SizedBox(height: 20),
                            _ThingsToDoSection(
                              activities: _activities,
                              onChanged: _toggleActivity,
                              isEnabled: !_isCompleted,
                            ),
                            if (_canMarkCompleted) ...[
                              const SizedBox(height: 24),
                              OutlinedButton.icon(
                                onPressed: _isSaving ? null : _editPlan,
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit Plan'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(
                                    color: AppColors.primary,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed:
                                    _isSaving ? null : _completeDestination,
                                icon: _isSaving
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_circle_outline),
                                label: const Text(
                                  'Complete Destination',
                                ),
                              ),
                            ],
                            if (_canDelete) ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed:
                                    _isSaving ? null : _deleteDestination,
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: const Text('Delete Destination'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(
                                    color: AppColors.error,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
      ),
    );
  }
}

// ── Helper functions (top-level, reused across widgets) ─────────────────────

DateTime? _parseVisitDateTimeFromMap(Map<String, dynamic> destination) {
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

DateTime? _parseDateTimeValue(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

String _formatRupiahValue(Object value) {
  final number = value is num ? value : num.tryParse(value.toString());
  if (number == null) return '-';
  return 'Rp ${NumberFormat.decimalPattern('id_ID').format(number)}';
}

double? _parseDoubleValue(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

Future<void> _openMapUrl(
  BuildContext context,
  double latitude,
  double longitude,
  String? googleMapsUrl,
) async {
  final Uri uri;
  if (googleMapsUrl != null && googleMapsUrl.trim().isNotEmpty) {
    uri = Uri.parse(googleMapsUrl.trim());
  } else {
    uri = Uri.parse(
      'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=16/$latitude/$longitude',
    );
  }

  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open map')),
      );
    }
  }
}

// ── Section header widget ────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

// ── Status chip ──────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (Color bg, Color fg, IconData icon) = switch (status) {
      'completed' => (
          const Color(0xFF2E7D32).withAlpha(30),
          const Color(0xFF2E7D32),
          Icons.check_circle_rounded,
        ),
      'planned' => (
          AppColors.primary.withAlpha(30),
          AppColors.primary,
          Icons.schedule_rounded,
        ),
      _ => (
          isDark
              ? AppColors.borderDark.withAlpha(80)
              : AppColors.borderLight.withAlpha(180),
          isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          Icons.flag_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            status[0].toUpperCase() + status.substring(1),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Destination section ──────────────────────────────────────────────────────

class _DestinationSummary extends StatelessWidget {
  const _DestinationSummary({
    required this.destination,
    required this.showBudget,
  });

  final Map<String, dynamic> destination;
  final bool showBudget;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final placeName = destination['place_name'] as String? ?? 'Untitled';
    final address = destination['address'] as String? ?? '-';
    final memo = destination['memo'] as String?;
    final status = destination['status'] as String? ?? 'planned';
    final budget = destination['budget'];
    final latitude = _parseDoubleValue(destination['latitude']);
    final longitude = _parseDoubleValue(destination['longitude']);
    final googleMapsUrl = destination['google_maps_url'] as String?;
    final completedAt = _parseDateTimeValue(destination['completed_at']);
    final visitDateTime = _parseVisitDateTimeFromMap(destination);
    final visitDate = visitDateTime == null
        ? destination['visit_date']?.toString() ?? '-'
        : DateFormat('d MMMM yyyy').format(visitDateTime);
    final visitTime = visitDateTime == null
        ? '-'
        : DateFormat('hh:mm a').format(visitDateTime);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── 📍 Destination ────────────────────────────────────────────────
        _SectionCard(
          icon: Icons.place_rounded,
          title: 'Destination',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                placeName,
                style: textTheme.headlineLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _DetailRow(
                icon: Icons.location_on_outlined,
                label: 'Address',
                value: address,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Status',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(width: 12),
                  _StatusChip(status: status),
                ],
              ),
              if (status == 'completed' && completedAt != null) ...[
                const SizedBox(height: 4),
                _DetailRow(
                  icon: Icons.check_circle_outline,
                  label: 'Completed',
                  value: DateFormat('d MMMM yyyy, hh:mm a').format(completedAt),
                ),
              ],
              if (showBudget) ...[
                const SizedBox(height: 4),
                _DetailRow(
                  icon: Icons.payments_outlined,
                  label: 'Budget',
                  value: budget == null ? '-' : _formatRupiahValue(budget),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── 📅 Visit Schedule ────────────────────────────────────────────
        _SectionCard(
          icon: Icons.calendar_month_rounded,
          title: 'Visit Schedule',
          child: Column(
            children: [
              _DetailRow(
                icon: Icons.calendar_today_rounded,
                label: 'Visit Date',
                value: visitDate,
              ),
              const SizedBox(height: 4),
              _DetailRow(
                icon: Icons.schedule_rounded,
                label: 'Visit Time',
                value: visitTime,
              ),
            ],
          ),
        ),

        if (memo != null && memo.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          // ── 📝 Notes ────────────────────────────────────────────────────
          _SectionCard(
            icon: Icons.notes_rounded,
            title: 'Notes',
            child: Text(
              memo.trim(),
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                height: 1.5,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
          ),
        ],

        const SizedBox(height: 16),

        // ── 🗺️ Location ──────────────────────────────────────────────────
        _LocationSection(
          latitude: latitude,
          longitude: longitude,
          address: address,
          googleMapsUrl: googleMapsUrl,
        ),
      ],
    );
  }
}

// ── Location section ─────────────────────────────────────────────────────────

class _LocationSection extends StatelessWidget {
  const _LocationSection({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.googleMapsUrl,
  });

  final double? latitude;
  final double? longitude;
  final String address;
  final String? googleMapsUrl;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasCoords = latitude != null && longitude != null;

    return _SectionCard(
      icon: Icons.map_outlined,
      title: 'Location',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DetailRow(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: address,
          ),
          if (hasCoords) ...[
            const SizedBox(height: 4),
            _DetailRow(
              icon: Icons.my_location_rounded,
              label: 'Latitude',
              value: latitude!.toStringAsFixed(6),
            ),
            const SizedBox(height: 4),
            _DetailRow(
              icon: Icons.my_location_rounded,
              label: 'Longitude',
              value: longitude!.toStringAsFixed(6),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: textTheme.bodyMedium?.color,
                ),
                const SizedBox(width: 8),
                Text(
                  'Location coordinates are not available.',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: hasCoords
                ? () => _openMapUrl(
                      context,
                      latitude!,
                      longitude!,
                      googleMapsUrl,
                    )
                : null,
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Open Map'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              disabledForegroundColor: AppColors.primary.withAlpha(80),
              disabledMouseCursor: SystemMouseCursors.forbidden,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditPlanData {
  const _EditPlanData({
    required this.placeName,
    required this.address,
    required this.placeId,
    required this.latitude,
    required this.longitude,
    required this.visitDateTime,
    required this.memo,
    required this.budget,
    required this.activities,
    required this.deletedActivityIds,
  });

  final String placeName;
  final String address;
  final String? placeId;
  final double? latitude;
  final double? longitude;
  final DateTime visitDateTime;
  final String memo;
  final double? budget;
  final List<Map<String, dynamic>> activities;
  final List<String> deletedActivityIds;
}

class _EditableActivityItem {
  _EditableActivityItem({
    required this.controller,
    this.id,
    this.isCompleted = false,
  });

  final TextEditingController controller;
  final String? id;
  bool isCompleted;

  void dispose() {
    controller.dispose();
  }
}

class _EditPlanSheet extends StatefulWidget {
  const _EditPlanSheet({
    required this.destination,
    required this.activities,
    required this.showBudget,
  });

  final Map<String, dynamic> destination;
  final List<Map<String, dynamic>> activities;
  final bool showBudget;

  @override
  State<_EditPlanSheet> createState() => _EditPlanSheetState();
}

class _EditPlanSheetState extends State<_EditPlanSheet> {
  final _formKey = GlobalKey<FormState>();
  final _placeNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _memoController = TextEditingController();
  final _budgetController = TextEditingController();
  final List<_EditableActivityItem> _items = [];
  final List<String> _deletedActivityIds = [];

  DateTime? _visitDateTime;
  String? _placeId;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _placeNameController.text =
        widget.destination['place_name'] as String? ?? '';
    _addressController.text = widget.destination['address'] as String? ?? '';
    _memoController.text = widget.destination['memo'] as String? ?? '';
    _visitDateTime = _parseVisitDateTime(widget.destination);
    _placeId = widget.destination['place_id'] as String?;
    _latitude = _parseDouble(widget.destination['latitude']);
    _longitude = _parseDouble(widget.destination['longitude']);

    final budget = widget.destination['budget'];
    if (budget != null) {
      _budgetController.text = _formatBudgetInput(budget);
    }

    for (final activity in widget.activities) {
      _items.add(
        _EditableActivityItem(
          id: activity['id']?.toString(),
          controller: TextEditingController(
            text: activity['title'] as String? ?? '',
          ),
          isCompleted: activity['is_completed'] == true,
        ),
      );
    }

    if (_items.isEmpty) {
      _items.add(_EditableActivityItem(controller: TextEditingController()));
    }
  }

  @override
  void dispose() {
    _placeNameController.dispose();
    _addressController.dispose();
    _memoController.dispose();
    _budgetController.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _selectDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _visitDateTime ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _visitDateTime == null
          ? TimeOfDay.now()
          : TimeOfDay.fromDateTime(_visitDateTime!),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _visitDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _addItem() {
    setState(() {
      _items.add(_EditableActivityItem(controller: TextEditingController()));
    });
  }

  void _deleteItem(int index) {
    setState(() {
      final item = _items.removeAt(index);
      final id = item.id;
      if (id != null) _deletedActivityIds.add(id);
      item.dispose();
      if (_items.isEmpty) {
        _items.add(_EditableActivityItem(controller: TextEditingController()));
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final visitDateTime = _visitDateTime;
    if (visitDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select visit date and time')),
      );
      return;
    }

    final activities = <Map<String, dynamic>>[];
    final deletedActivityIds = [..._deletedActivityIds];

    for (final item in _items) {
      final title = item.controller.text.trim();
      if (title.isEmpty) {
        final id = item.id;
        if (id != null) deletedActivityIds.add(id);
        continue;
      }

      activities.add({
        if (item.id != null) 'id': item.id,
        'title': title,
        'is_completed': item.isCompleted,
      });
    }

    Navigator.pop(
      context,
      _EditPlanData(
        placeName: _placeNameController.text.trim(),
        address: _addressController.text.trim(),
        placeId: _placeId,
        latitude: _latitude,
        longitude: _longitude,
        visitDateTime: visitDateTime,
        memo: _memoController.text,
        budget: widget.showBudget ? _parseBudget(_budgetController.text) : null,
        activities: activities,
        deletedActivityIds: deletedActivityIds.toSet().toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 20, 24, bottomInset + 24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit Plan',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _placeNameController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Place Name',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Place name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                PlaceSearchField(
                  initialText: _placeNameController.text,
                  onPlaceSelected: (place) {
                    setState(() {
                      _placeNameController.text = place.placeName;
                      _addressController.text = place.address;
                      _placeId = place.placeId;
                      _latitude = place.latitude;
                      _longitude = place.longitude;
                    });
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _addressController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Address is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _selectDateTime,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Visit Date & Time',
                      prefixIcon: Icon(Icons.calendar_today_rounded),
                    ),
                    child: Text(
                      _visitDateTime == null
                          ? 'Pick a date & time'
                          : DateFormat('d MMMM yyyy, hh:mm a')
                              .format(_visitDateTime!),
                      style: textTheme.titleMedium,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _memoController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Memo',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                if (widget.showBudget) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _budgetController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Budget',
                      prefixText: 'Rp ',
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  'Things To Do',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (var index = 0; index < _items.length; index++) ...[
                  Row(
                    children: [
                      Checkbox(
                        value: _items[index].isCompleted,
                        activeColor: AppColors.primary,
                        onChanged: (value) {
                          setState(() {
                            _items[index].isCompleted = value ?? false;
                          });
                        },
                      ),
                      Expanded(
                        child: TextFormField(
                          controller: _items[index].controller,
                          decoration: InputDecoration(
                            labelText: 'Item ${index + 1}',
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _deleteItem(index),
                        icon: const Icon(Icons.delete_outline_rounded),
                        color: Theme.of(context).colorScheme.error,
                        tooltip: 'Delete item',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _addItem,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('+ Add Item'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: _save,
                  child: const Text('Save Update'),
                ),
              ],
            ),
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

  double? _parseBudget(String value) {
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return double.tryParse(digitsOnly);
  }

  String _formatBudgetInput(Object value) {
    final number = value is num ? value : num.tryParse(value.toString());
    if (number == null) return '';
    return NumberFormat.decimalPattern('id_ID').format(number);
  }

  double? _parseDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

class _CompletedMemorySection extends StatelessWidget {
  const _CompletedMemorySection({
    required this.destination,
  });

  final Map<String, dynamic> destination;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final photoUrl = destination['completed_photo_url'] as String?;
    final note = destination['completed_note'] as String?;
    final rating = _parseRating(destination['rating']);
    final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;
    final hasNote = note != null && note.trim().isNotEmpty;

    if (!hasPhoto && rating == null && !hasNote) {
      return _SectionCard(
        icon: Icons.star_rounded,
        title: 'Memory',
        child: Text(
          'No memory details added',
          style: textTheme.bodyMedium,
        ),
      );
    }

    return _SectionCard(
      icon: Icons.star_rounded,
      title: 'Memory',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPhoto) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                photoUrl,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
          if (rating != null) ...[
            if (hasPhoto) const SizedBox(height: 14),
            _RatingStars(value: rating),
          ],
          if (hasNote) ...[
            if (hasPhoto || rating != null) const SizedBox(height: 14),
            Text(
              note.trim(),
              style: textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }

  int? _parseRating(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}

class _MomentCompletedData {
  const _MomentCompletedData({
    required this.note,
    required this.rating,
    required this.photo,
  });

  final String note;
  final int? rating;
  final XFile? photo;
}

class _MomentCompletedSheet extends StatefulWidget {
  const _MomentCompletedSheet({
    required this.imagePicker,
  });

  final ImagePicker imagePicker;

  @override
  State<_MomentCompletedSheet> createState() => _MomentCompletedSheetState();
}

class _MomentCompletedSheetState extends State<_MomentCompletedSheet> {
  final _noteController = TextEditingController();
  XFile? _photo;
  int? _rating;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await widget.imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _photo = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 20, 24, bottomInset + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Moment Completed',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(
                  _photo == null ? 'Memory Photo optional' : 'Photo selected',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Rating optional',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _EditableRatingStars(
                value: _rating,
                onChanged: (value) => setState(() => _rating = value),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Memory Note optional',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    _MomentCompletedData(
                      note: _noteController.text,
                      rating: _rating,
                      photo: _photo,
                    ),
                  );
                },
                child: const Text('Save Moment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditableRatingStars extends StatelessWidget {
  const _EditableRatingStars({
    required this.value,
    required this.onChanged,
  });

  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      children: [
        for (var index = 1; index <= 5; index++)
          IconButton(
            onPressed: () => onChanged(value == index ? null : index),
            icon: Icon(
              index <= (value ?? 0)
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              color: AppColors.primary,
              size: 32,
            ),
            tooltip: '$index star',
          ),
      ],
    );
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
            size: 24,
          ),
      ],
    );
  }
}

class _ThingsToDoSection extends StatelessWidget {
  const _ThingsToDoSection({
    required this.activities,
    required this.onChanged,
    required this.isEnabled,
  });

  final List<Map<String, dynamic>> activities;
  final void Function(int index, bool isCompleted) onChanged;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _SectionCard(
      icon: Icons.checklist_rounded,
      title: 'Things To Do',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (activities.isEmpty)
            Text(
              'No things to do yet',
              style: textTheme.bodyMedium,
            )
          else
            for (var index = 0; index < activities.length; index++)
              _ActivityCheckboxTile(
                activity: activities[index],
                onChanged: (value) => onChanged(index, value),
                isEnabled: isEnabled,
              ),
        ],
      ),
    );
  }
}

class _ActivityCheckboxTile extends StatelessWidget {
  const _ActivityCheckboxTile({
    required this.activity,
    required this.onChanged,
    required this.isEnabled,
  });

  final Map<String, dynamic> activity;
  final ValueChanged<bool> onChanged;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final isCompleted = activity['is_completed'] == true;
    final title = activity['title'] as String? ?? '';
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: CheckboxListTile(
        value: isCompleted,
        onChanged: isEnabled ? (value) => onChanged(value ?? false) : null,
        activeColor: AppColors.primary,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            decoration: isCompleted ? TextDecoration.lineThrough : null,
            color: isCompleted ? Theme.of(context).hintColor : null,
          ),
        ),
      ),
    );
  }
}
