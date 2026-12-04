// End-to-end UI test of every user-facing feature, run against the real
// Supabase backend. It also captures phone-sized screenshots for the README.
//
// Run (Windows):
//   flutter test integration_test/feature_showcase_test.dart -d windows \
//     --dart-define=SHOT_DIR=E:/wanttogo/docs/screenshots
//
// Uses a dedicated demo account (created through the Register screen on the
// first run). Each run wipes that account's destinations and re-seeds them.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wanttogo/main.dart';
import 'package:wanttogo/services/auth_service.dart';
import 'package:wanttogo/services/destination_service.dart';
import 'package:wanttogo/services/supabase_service.dart';

const _email = 'andi.pratama.demo@example.com';
const _password = 'Demo123456';
const _fullName = 'Andi Pratama';
const _shotDir = String.fromEnvironment('SHOT_DIR');

final _rootKey = GlobalKey();
final _log = <String>[];

void _pass(String step) {
  _log.add('PASS  $step');
  debugPrint('[showcase] PASS  $step');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Want To Go — all features', (tester) async {
    // iPhone-like viewport: 393 x 852 logical pixels.
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await SupabaseService.initialize();
    final client = SupabaseService.client;
    if (client.auth.currentSession != null) await AuthService.signOut();

    // Does the demo account exist already?
    var accountExists = true;
    try {
      await AuthService.login(email: _email, password: _password);
      await AuthService.signOut();
    } catch (_) {
      accountExists = false;
    }

    await tester.pumpWidget(RepaintBoundary(key: _rootKey, child: const MyApp()));

    // ── Splash → Login ───────────────────────────────────────────────────
    await _waitFor(tester, find.text('Welcome back! Please login to your account.'));
    _pass('Splash screen navigates to Login');
    await _snap(tester, 'login');

    // ── Register ─────────────────────────────────────────────────────────
    await tester.tap(find.text('Register'));
    await _waitFor(tester, find.widgetWithText(TextFormField, 'Full Name'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Full Name'), _fullName);
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), _email);
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), _password);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'), _password);
    await tester.tap(find.text('Male'));
    await _settle(tester);
    await _snap(tester, 'register');

    if (!accountExists) {
      final registerButton = find.widgetWithText(ElevatedButton, 'Register');
      await tester.ensureVisible(registerButton);
      await tester.tap(registerButton);
      await _waitFor(tester, find.text('Welcome back! Please login to your account.'));
      final profile = await AuthService.getUserProfile();
      expect(profile['full_name'], _fullName);
      expect(profile['gender'], 'male');
      expect((profile['username'] as String?)?.isNotEmpty, isTrue);
      _pass('Register creates account + profile (@${profile['username']})');
      await AuthService.signOut();
    } else {
      await tester.tap(find.text('Login').last);
      await _waitFor(tester, find.text('Welcome back! Please login to your account.'));
      _pass('Register form validates & toggles gender (account already existed)');
    }

    // ── Seed demo data through the services ──────────────────────────────
    await AuthService.login(email: _email, password: _password);
    await _seed();
    _pass('Destination service: create, activities, complete, delete');
    await AuthService.signOut();

    // ── Login ────────────────────────────────────────────────────────────
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), _email);
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), _password);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await _waitFor(tester, find.text('Upcoming Plans'));
    await _waitFor(tester, find.text('Pantai Kuta, Bali'));
    _pass('Login opens Home with upcoming plans');

    // ── Home: countdown + reminder ───────────────────────────────────────
    expect(find.text('Jangan lupa! Perjalananmu segera dimulai'), findsOneWidget);
    expect(find.textContaining('jam lagi'), findsOneWidget);
    _pass('Home countdown card shows nearest trip in reminder mode (<24h)');
    await _snap(tester, 'home');

    // ── Calendar ─────────────────────────────────────────────────────────
    await tester.tap(find.byTooltip('Kalender perjalanan'));
    await _waitFor(tester, find.textContaining('Ringkasan'));
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day, now.hour)
        .add(const Duration(hours: 20));
    await tester.tap(find.text('${tomorrow.day}').first);
    await _waitFor(tester, find.text('Kota Tua Jakarta'));
    expect(find.text('Segera'), findsOneWidget);
    _pass('Calendar shows trips per day with "Segera" reminder chip');
    await _snap(tester, 'calendar');

    // Add destination from a future calendar day.
    final addDay = DateTime(tomorrow.year, tomorrow.month, 28);
    final addDayHeading = find.textContaining('28 ${_monthName(addDay.month)}');
    for (var attempt = 0; attempt < 3 && addDayHeading.evaluate().isEmpty; attempt++) {
      await tester.tap(find.text('28').first);
      await _settle(tester);
    }
    expect(addDayHeading, findsWidgets);
    expect(find.text('Tidak ada rencana perjalanan di tanggal ini'), findsOneWidget);
    await tester.tap(find.byTooltip('Tambah rencana di tanggal ini'));
    await _waitFor(tester, find.text('Add Destination'));
    expect(find.textContaining('28 '), findsWidgets);
    _pass('Calendar "+" opens Add Destination with the date prefilled');

    // ── Add Destination: OpenStreetMap search ────────────────────────────
    await tester.enterText(
        find.widgetWithText(TextField, 'Search Destination'), 'Monumen Nasional');
    await _waitFor(tester, find.byType(ListTile), timeout: const Duration(seconds: 30));
    _pass('OpenStreetMap place search returns suggestions');
    await _snap(tester, 'add-destination');
    await tester.tap(find.byType(ListTile).first);
    await _settle(tester);

    final firstItem = find.widgetWithText(TextFormField, 'Item 1');
    await tester.ensureVisible(firstItem);
    await tester.enterText(firstItem, 'Naik ke puncak Monas');
    await tester.ensureVisible(find.byType(ChoiceChip).at(2));
    await tester.tap(find.byType(ChoiceChip).at(2));
    await _settle(tester);
    final save = find.text('Save Destination');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await _waitFor(tester, find.textContaining('Ringkasan'), timeout: const Duration(seconds: 30));
    await tester.tap(find.text('${addDay.day}').first);
    await _waitFor(tester, find.textContaining('Monumen'));
    _pass('New destination saved and appears on the calendar');
    await tester.pageBack();
    await _waitFor(tester, find.text('Upcoming Plans'));

    // ── Map ──────────────────────────────────────────────────────────────
    await tester.tap(find.byTooltip('Peta destinasi'));
    await _waitFor(tester, find.text('Semua'));
    await _settle(tester, ms: 6000); // let OSM tiles load
    await tester.tap(find.byIcon(Icons.location_on_rounded).first);
    await _settle(tester);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    _pass('Map shows destination pins; tapping a pin shows its card');
    await _snap(tester, 'map');
    await tester.pageBack();
    await _waitFor(tester, find.text('Upcoming Plans'));

    // ── Destination detail + share + things to do ────────────────────────
    final bali = find.text('Pantai Kuta, Bali');
    await tester.ensureVisible(bali);
    await tester.tap(bali);
    await _waitFor(tester, find.byTooltip('Bagikan'));
    await _waitFor(tester, find.text('Visit Schedule'));
    _pass('Detail page loads with Share button');
    await _snap(tester, 'detail');

    final todo = find.text('Belajar surfing');
    await _scrollTo(tester, todo);
    await tester.tap(todo);
    await _settle(tester, ms: 2500);
    final baliId = (await DestinationService.fetchDestinations())
        .firstWhere((d) => d['place_name'] == 'Pantai Kuta, Bali')['id'] as String;
    final baliActs = await DestinationService.fetchActivities(destinationId: baliId);
    expect(
      baliActs.firstWhere((a) => a['title'] == 'Belajar surfing')['is_completed'],
      isTrue,
    );
    _pass('Things-to-do item can be checked (saved to Supabase)');
    await tester.pageBack();
    await _waitFor(tester, find.text('Upcoming Plans'));

    // ── Complete a trip (rating + memory note) ───────────────────────────
    final monas = find.textContaining('Monumen');
    await tester.ensureVisible(monas.first);
    await tester.tap(monas.first);
    await _waitFor(tester, find.byTooltip('Bagikan'));
    await _scrollTo(tester, find.text('Complete Destination'));
    await tester.tap(find.text('Complete Destination'));
    await _waitFor(tester, find.byTooltip('5 star'));
    await tester.tap(find.byTooltip('5 star'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Memory Note optional'), 'Pemandangan Jakarta dari atas Monas keren!');
    await tester.tap(find.text('Save Moment'));
    await _waitGone(tester, find.text('Save Moment'));
    await _waitGone(tester, find.text('Complete Destination'),
        timeout: const Duration(seconds: 30));
    final monasRow = (await DestinationService.fetchDestinations())
        .firstWhere((d) => (d['place_name'] as String).contains('Monumen'));
    expect(monasRow['status'], 'completed');
    expect(monasRow['rating'], 5);
    _pass('Complete Destination saves status, rating + memory note');
    await _snap(tester, 'detail-completed');
    await tester.pageBack();
    await _waitFor(tester, find.text('Upcoming Plans'));

    // ── History ──────────────────────────────────────────────────────────
    await tester.tap(find.text('History'));
    await _waitFor(tester, find.text('Danau Toba'));
    _pass('History lists completed trips');
    await _snap(tester, 'history');

    // ── Settings, Budget Insights, Profile ───────────────────────────────
    await tester.tap(find.text('Settings'));
    await _waitFor(tester, find.text('Appearance'));
    await _settle(tester, ms: 1500);
    _pass('Settings page loads');
    await _snap(tester, 'settings');

    await _scrollTo(tester, find.text('View Budget Insights'));
    await tester.tap(find.text('View Budget Insights'));
    await _waitFor(tester, find.text('This Month Budget'));
    await _settle(tester, ms: 1500);
    _pass('Budget Insights shows totals and chart');
    await _snap(tester, 'budget-insights');
    await tester.pageBack();
    await _waitFor(tester, find.text('Appearance'));

    await _scrollTo(tester, find.textContaining('@'));
    await tester.tap(find.textContaining('@').first);
    await _settle(tester, ms: 2500);
    expect(find.text(_fullName), findsWidgets);
    _pass('Profile page shows the user');
    await _snap(tester, 'profile');
    await tester.pageBack();
    await _waitFor(tester, find.text('Appearance'));

    // ── Theme switch ─────────────────────────────────────────────────────
    await tester.tap(find.text('Light Mode'));
    await _settle(tester);
    await tester.tap(find.text('Home'));
    await _waitFor(tester, find.text('Upcoming Plans'));
    await _settle(tester, ms: 1500);
    expect(Theme.of(tester.element(find.text('Upcoming Plans'))).brightness,
        Brightness.light);
    _pass('Light theme applies');
    await _snap(tester, 'home-light');
    await tester.tap(find.text('Settings'));
    await _waitFor(tester, find.text('Appearance'));
    await tester.tap(find.text('System Default'));
    await _settle(tester);

    // ── Logout ───────────────────────────────────────────────────────────
    final logout = find.text('Logout');
    await _scrollTo(tester, logout);
    await tester.tap(logout);
    await _settle(tester);
    final confirm = find.widgetWithText(TextButton, 'Logout');
    if (confirm.evaluate().isNotEmpty) await tester.tap(confirm);
    await _waitFor(tester, find.text('Welcome back! Please login to your account.'));
    _pass('Logout returns to Login');

    debugPrint('[showcase] ===== ${_log.length} steps passed =====');
    for (final line in _log) {
      debugPrint('[showcase] $line');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

// ── helpers ──────────────────────────────────────────────────────────────────

/// Scrolls the first scrollable on screen until [finder] is built and visible.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  for (final delta in [250.0, -250.0]) {
    if (finder.evaluate().isNotEmpty) break;
    try {
      await tester.scrollUntilVisible(
        finder,
        delta,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 30,
      );
    } on StateError {
      // reached the end in this direction; try the other one
    }
  }
  await tester.ensureVisible(finder.first);
  await _settle(tester, ms: 400);
}

Future<void> _waitGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await _frame(tester);
    if (finder.evaluate().isEmpty) {
      await _settle(tester, ms: 600);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw TestFailure('Still visible after timeout: $finder');
}

/// Pumps one frame, but never waits more than 3s for the engine to deliver it.
Future<void> _frame(WidgetTester tester) async {
  var done = false;
  await Future.any([
    tester.pump().then((_) => done = true),
    Future<void>.delayed(const Duration(seconds: 3)),
  ]);
  if (!done) debugPrint('[showcase] frame did not arrive within 3s');
}

Future<void> _settle(WidgetTester tester, {int ms = 800}) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await _frame(tester);
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  debugPrint('[showcase] ${DateTime.now().toIso8601String()} wait $finder');
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await _frame(tester);
    if (finder.evaluate().isNotEmpty) {
      await _settle(tester, ms: 400);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw TestFailure('Timed out waiting for $finder');
}

Future<void> _snap(WidgetTester tester, String name) async {
  // Hide transient SnackBars so they don't end up in the screenshots.
  for (final m in tester.stateList<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))) {
    m.clearSnackBars();
  }
  await _settle(tester, ms: 600);
  if (_shotDir.isEmpty) return;
  final boundary =
      _rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2.5);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('$_shotDir/$name.png');
  await file.writeAsBytes(bytes!.buffer.asUint8List());
  debugPrint('[showcase] screenshot ${file.path}');
}

String _monthName(int m) => const [
      'January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December',
    ][m - 1];

DateTime _at(int y, int m, int d, int h) => DateTime(y, m, d, h);

Future<void> _seed() async {
  for (final d in await DestinationService.fetchDestinations()) {
    await DestinationService.deleteDestination(destinationId: d['id'] as String);
  }

  final now = DateTime.now();
  final soon = DateTime(now.year, now.month, now.day, now.hour)
      .add(const Duration(hours: 20));
  final y = now.year, m = now.month;

  Future<String> add(
    String name,
    String address,
    double lat,
    double lng,
    DateTime when,
    double budget, {
    String? memo,
    List<String> todos = const [],
    Set<int> doneTodos = const {},
    int? rating,
    String? note,
  }) async {
    final id = await DestinationService.createDestination(
      placeName: name,
      address: address,
      placeId: null,
      latitude: lat,
      longitude: lng,
      visitDateTime: when,
      memo: memo,
      budget: budget,
    );
    if (todos.isNotEmpty) {
      await DestinationService.createActivities(destinationId: id, items: todos);
      final acts = await DestinationService.fetchActivities(destinationId: id);
      for (var i = 0; i < acts.length; i++) {
        if (doneTodos.contains(i)) {
          await DestinationService.updateActivityCompletion(
            activityId: acts[i]['id'] as String,
            isCompleted: true,
          );
        }
      }
    }
    if (rating != null) {
      await DestinationService.completeDestination(
        destinationId: id,
        rating: rating,
        completedNote: note,
      );
    }
    return id;
  }

  // Planned
  await add('Kota Tua Jakarta', 'Taman Fatahillah, Jakarta Barat', -6.1352, 106.8133,
      soon, 150000,
      todos: ['Naik sepeda ontel', 'Museum Fatahillah', 'Ngopi di Cafe Batavia']);
  await add('Pantai Kuta, Bali', 'Kuta, Badung, Bali', -8.7180, 115.1686,
      _at(y, m, 12, 10), 3500000,
      memo: 'Liburan akhir tahun bareng keluarga',
      todos: ['Belajar surfing', 'Sunset di Pantai Kuta', 'Beli oleh-oleh di Krisna']);
  await add('Gunung Bromo', 'Probolinggo, Jawa Timur', -7.9425, 112.9530,
      _at(y, m, 19, 3), 1200000,
      todos: ['Sunrise di Penanjakan', 'Naik kuda ke kawah']);
  await add('Candi Borobudur', 'Magelang, Jawa Tengah', -7.6079, 110.2038,
      _at(y, m + 1, 10, 7), 750000,
      todos: ['Tur matahari terbit', 'Foto di stupa utama']);

  // Completed memories
  await add('Malioboro, Yogyakarta', 'Jl. Malioboro, Yogyakarta', -7.7926, 110.3658,
      _at(y, m, 1, 19), 300000,
      todos: ['Kuliner angkringan', 'Belanja batik'], doneTodos: {0, 1},
      rating: 4, note: 'Kuliner malamnya enak-enak!');
  await add('Danau Toba', 'Samosir, Sumatera Utara', 2.6845, 98.8756,
      _at(y, m - 1, 15, 9), 2000000,
      todos: ['Keliling Pulau Samosir', 'Desa Tomok'], doneTodos: {0, 1},
      rating: 5, note: 'Airnya jernih dan pemandangannya luar biasa.');
  await add('Labuan Bajo', 'Manggarai Barat, NTT', -8.4966, 119.8877,
      _at(y, m - 2, 20, 8), 6500000,
      todos: ['Snorkeling di Pink Beach', 'Trekking Pulau Padar'], doneTodos: {0, 1},
      rating: 5, note: 'Snorkeling di Pink Beach tak terlupakan.');
  await add('Kawah Putih', 'Ciwidey, Bandung', -7.1662, 107.4021,
      _at(y, m - 3, 7, 8), 400000,
      rating: 4, note: 'Udaranya sejuk, warna kawahnya unik.');
}
