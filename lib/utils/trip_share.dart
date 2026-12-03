import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'destination_dates.dart';

/// Builds a human-friendly summary of a trip for sharing to chat apps.
String buildTripShareText(
  Map<String, dynamic> destination, {
  List<Map<String, dynamic>> activities = const [],
  bool includeBudget = false,
}) {
  final placeName = destination['place_name']?.toString() ?? 'Destinasi';
  final address = destination['address']?.toString().trim() ?? '';
  final isCompleted = destination['status'] == 'completed';
  final visit = parseVisitDateTime(destination);
  final buffer = StringBuffer();

  buffer.writeln(
    isCompleted
        ? '✅ Kenangan perjalanan ke $placeName'
        : '✈️ Rencana perjalanan ke $placeName',
  );
  buffer.writeln();
  if (address.isNotEmpty && address != placeName) buffer.writeln('📍 $address');
  if (visit != null) {
    final pattern =
        hasVisitTime(destination) ? 'EEEE, d MMMM yyyy · HH:mm' : 'EEEE, d MMMM yyyy';
    buffer.writeln('🗓️ ${DateFormat(pattern).format(visit)}');
  }

  final budget = destination['budget'];
  if (includeBudget && budget is num && budget > 0) {
    buffer.writeln(
      '💰 Budget: Rp ${NumberFormat.decimalPattern('id_ID').format(budget)}',
    );
  }

  if (isCompleted) {
    final rating = destination['rating'];
    if (rating is num && rating > 0) {
      buffer.writeln('⭐ ${'★' * rating.toInt()}${'☆' * (5 - rating.toInt())}');
    }
    final note = destination['completed_note']?.toString().trim() ?? '';
    if (note.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('"$note"');
    }
  }

  final todos = activities
      .where((a) => (a['title']?.toString().trim() ?? '').isNotEmpty)
      .toList();
  if (todos.isNotEmpty) {
    buffer.writeln();
    buffer.writeln('📝 Things to do:');
    for (final a in todos) {
      final done = a['is_completed'] == true;
      buffer.writeln('${done ? '☑' : '☐'} ${a['title'].toString().trim()}');
    }
  }

  final lat = double.tryParse(destination['latitude']?.toString() ?? '');
  final lng = double.tryParse(destination['longitude']?.toString() ?? '');
  if (lat != null && lng != null) {
    buffer.writeln();
    buffer.writeln(
      '🗺️ Lihat di peta: https://www.openstreetmap.org/?mlat=$lat&mlon=$lng#map=16/$lat/$lng',
    );
  }

  buffer.writeln();
  buffer.write('— Dibagikan dari Want To Go');
  return buffer.toString();
}

/// Opens the system share sheet for a trip. [context] should belong to the
/// widget that triggered the share so iPad popovers anchor correctly.
Future<void> shareTrip(
  BuildContext context,
  Map<String, dynamic> destination, {
  List<Map<String, dynamic>> activities = const [],
  bool includeBudget = false,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin =
      box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  final placeName = destination['place_name']?.toString() ?? 'Destinasi';

  await SharePlus.instance.share(
    ShareParams(
      text: buildTripShareText(
        destination,
        activities: activities,
        includeBudget: includeBudget,
      ),
      subject: 'Perjalanan ke $placeName',
      sharePositionOrigin: origin,
    ),
  );
}
