import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wanttogo/utils/trip_share.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final planned = <String, dynamic>{
    'place_name': 'Monas',
    'address': 'Gambir, Jakarta Pusat',
    'visit_date': '2026-12-20',
    'visit_datetime': null,
    'status': 'planned',
    'budget': 150000,
    'latitude': -6.1754,
    'longitude': 106.8272,
  };

  test('planned trip includes place, address, date and map link', () {
    final text = buildTripShareText(planned);
    expect(text, contains('Rencana perjalanan ke Monas'));
    expect(text, contains('📍 Gambir, Jakarta Pusat'));
    expect(text, contains('20 December 2026'));
    expect(text, contains('openstreetmap.org/?mlat=-6.1754&mlon=106.8272'));
    expect(text, endsWith('Dibagikan dari Want To Go'));
  });

  test('budget is only included when requested', () {
    expect(buildTripShareText(planned), isNot(contains('Budget')));
    expect(
      buildTripShareText(planned, includeBudget: true),
      contains('💰 Budget: Rp 150.000'),
    );
  });

  test('things to do skip empty titles and show completion', () {
    final text = buildTripShareText(planned, activities: [
      {'title': 'Naik ke puncak', 'is_completed': true},
      {'title': '  ', 'is_completed': false},
      {'title': 'Foto di taman', 'is_completed': false},
    ]);
    expect(text, contains('☑ Naik ke puncak'));
    expect(text, contains('☐ Foto di taman'));
    expect('☐'.allMatches(text).length, 1);
  });

  test('completed trip shows memory, rating and note', () {
    final text = buildTripShareText({
      ...planned,
      'status': 'completed',
      'rating': 4,
      'completed_note': 'Seru sekali!',
    });
    expect(text, contains('Kenangan perjalanan ke Monas'));
    expect(text, contains('★★★★☆'));
    expect(text, contains('"Seru sekali!"'));
  });
}
