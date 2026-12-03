import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wanttogo/services/auth_service.dart';
import 'package:wanttogo/services/destination_service.dart';
import 'package:wanttogo/services/location_service.dart';
import 'package:wanttogo/services/supabase_service.dart';

const _testEmail = 'wtgo.test.male@gmail.com';
const _testPassword = 'Test123456';
const _testGender = 'male';
const _testFullName = 'Want To Go Tester';

class SprintTestResult {
  SprintTestResult({
    required this.id,
    required this.feature,
    required this.steps,
    required this.expected,
    required this.actual,
    required this.status,
  });

  final String id;
  final String feature;
  final String steps;
  final String expected;
  final String actual;
  final String status;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final results = <SprintTestResult>[];
  late SupabaseClient client;
  late String destinationId;
  late String uniqueDestinationName;
  late DateTime visitDateTime;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SupabaseService.initialize();
    client = SupabaseService.client;
  });

  tearDownAll(() async {
    await _writeSummary(results);
  });

  Future<void> runCase({
    required String id,
    required String feature,
    required String steps,
    required String expected,
    required Future<String> Function() body,
  }) async {
    try {
      final actual = await body();
      final result = SprintTestResult(
        id: id,
        feature: feature,
        steps: steps,
        expected: expected,
        actual: actual,
        status: 'PASS',
      );
      results.add(result);
      // ignore: avoid_print
      print('PASS $id - $feature: $actual');
    } catch (error, stackTrace) {
      final result = SprintTestResult(
        id: id,
        feature: feature,
        steps: steps,
        expected: expected,
        actual: '$error',
        status: 'FAIL',
      );
      results.add(result);
      // ignore: avoid_print
      print('FAIL $id - $feature: $error');
      // ignore: avoid_print
      print(stackTrace);
      rethrow;
    }
  }

  testWidgets('Sprint 1 dedicated-account workflow', (tester) async {
    await runCase(
      id: 'TC-S1-001',
      feature: 'Register',
      steps:
          'Sign out any current session. If the dedicated test account cannot log in, register it with the required profile data.',
      expected:
          'The dedicated test account exists and no personal account is used.',
      body: () async {
        final mode = await _ensureDedicatedAccount(client);
        return 'Dedicated account ready via $mode for $_testEmail';
      },
    );

    await runCase(
      id: 'TC-S1-002',
      feature: 'Login',
      steps: 'Log in with the dedicated test account credentials.',
      expected: 'Supabase Auth has an active session for the test account.',
      body: () async {
        await client.auth.signOut();
        await AuthService.login(email: _testEmail, password: _testPassword);
        final user = AuthService.currentUser;
        expect(user, isNotNull);
        expect(user!.email, _testEmail);
        return 'Logged in as ${user.email}';
      },
    );

    await runCase(
      id: 'TC-S1-003',
      feature: 'Profile',
      steps: 'Load the profile row for the dedicated test account.',
      expected: 'Profile contains the expected full name, email, and gender.',
      body: () async {
        await _ensureProfile(client);
        final profile = await AuthService.getUserProfile();
        expect(profile['full_name'], _testFullName);
        expect(profile['email'], _testEmail);
        expect(profile['gender'], _testGender);
        return 'Profile loaded for ${profile['full_name']}';
      },
    );

    await runCase(
      id: 'TC-S1-004',
      feature: 'Username display',
      steps: 'Read the username stored on the test profile.',
      expected: 'A non-empty username is available for display.',
      body: () async {
        final username = await _ensureUsername(client);
        expect(username, isNotEmpty);
        return 'Username display value @$username';
      },
    );

    await runCase(
      id: 'TC-S1-005',
      feature: 'Theme settings',
      steps: 'Save Light, Dark, and System theme modes in preferences.',
      expected: 'The selected theme mode persists in shared preferences.',
      body: () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('theme_mode', 0);
        expect(prefs.getInt('theme_mode'), 0);
        await prefs.setInt('theme_mode', 1);
        expect(prefs.getInt('theme_mode'), 1);
        await prefs.setInt('theme_mode', 2);
        expect(prefs.getInt('theme_mode'), 2);
        return 'Theme preferences persisted for light, dark, and system';
      },
    );

    await runCase(
      id: 'TC-S1-006',
      feature: 'OpenStreetMap place search',
      steps: 'Search OpenStreetMap/Nominatim for a known destination.',
      expected: 'At least one place suggestion with coordinates is returned.',
      body: () async {
        final suggestions = await LocationService.search('Monas Jakarta');
        expect(suggestions, isNotEmpty);
        expect(suggestions.first.latitude, isNotNull);
        expect(suggestions.first.longitude, isNotNull);
        return 'Found ${suggestions.length} OSM suggestions; first is ${suggestions.first.placeName}';
      },
    );

    await runCase(
      id: 'TC-S1-007',
      feature: 'Create destination',
      steps:
          'Create a planned destination for the dedicated test account using a unique name.',
      expected: 'A new planned destination ID is returned.',
      body: () async {
        final runStamp = DateTime.now().toUtc().millisecondsSinceEpoch;
        uniqueDestinationName = 'WTG Sprint 1 $runStamp';
        visitDateTime = DateTime.now().add(const Duration(days: 14, hours: 3));
        destinationId = await DestinationService.createDestination(
          placeName: uniqueDestinationName,
          address: 'Monas, Gambir, Central Jakarta, Indonesia',
          placeId: 'sprint1-$runStamp',
          latitude: -6.175392,
          longitude: 106.827153,
          visitDateTime: visitDateTime,
          memo: 'Initial Sprint 1 automated test memo',
          budget: 100000,
        );
        expect(destinationId, isNotEmpty);
        return 'Created destination $destinationId named $uniqueDestinationName';
      },
    );

    await runCase(
      id: 'TC-S1-008',
      feature: 'Pick date and time',
      steps: 'Fetch the created destination and inspect visit_datetime.',
      expected: 'The selected date and time are saved.',
      body: () async {
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        final saved = DateTime.parse(destination['visit_datetime'].toString())
            .toLocal();
        expect(saved.year, visitDateTime.year);
        expect(saved.month, visitDateTime.month);
        expect(saved.day, visitDateTime.day);
        expect(saved.hour, visitDateTime.hour);
        return 'Saved visit date/time ${destination['visit_datetime']}';
      },
    );

    await runCase(
      id: 'TC-S1-009',
      feature: 'Budget preset/custom',
      steps:
          'Verify the preset budget on create, then update the plan with a custom budget.',
      expected: 'Budget is saved and can be changed to a custom value.',
      body: () async {
        var destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect((destination['budget'] as num).toInt(), 100000);
        await DestinationService.updateDestinationPlan(
          destinationId: destinationId,
          placeName: uniqueDestinationName,
          address: destination['address'].toString(),
          placeId: destination['place_id']?.toString(),
          latitude: (destination['latitude'] as num?)?.toDouble(),
          longitude: (destination['longitude'] as num?)?.toDouble(),
          visitDateTime: visitDateTime,
          memo: destination['memo']?.toString(),
          budget: 175000,
        );
        destination = await DestinationService.fetchDestinationById(destinationId);
        expect((destination['budget'] as num).toInt(), 175000);
        return 'Preset Rp 100.000 changed to custom Rp 175.000';
      },
    );

    await runCase(
      id: 'TC-S1-010',
      feature: 'Things To Do dynamic add/delete',
      steps: 'Create two activities, then delete one and add another.',
      expected: 'The final activity list reflects add and delete changes.',
      body: () async {
        await DestinationService.createActivities(
          destinationId: destinationId,
          items: ['Book train ticket', 'Pack camera'],
        );
        var activities = await DestinationService.fetchActivities(
          destinationId: destinationId,
        );
        expect(activities.map((a) => a['title']), contains('Book train ticket'));
        expect(activities.map((a) => a['title']), contains('Pack camera'));
        final deleteId = activities
            .firstWhere((a) => a['title'] == 'Pack camera')['id']
            .toString();
        await DestinationService.syncActivities(
          destinationId: destinationId,
          activities: [
            {
              'id': activities
                  .firstWhere((a) => a['title'] == 'Book train ticket')['id'],
              'title': 'Book train ticket',
              'is_completed': false,
            },
            {
              'title': 'Try local food',
              'is_completed': false,
            },
          ],
          deletedActivityIds: [deleteId],
        );
        activities = await DestinationService.fetchActivities(
          destinationId: destinationId,
        );
        expect(activities.map((a) => a['title']), contains('Book train ticket'));
        expect(activities.map((a) => a['title']), contains('Try local food'));
        expect(activities.map((a) => a['title']), isNot(contains('Pack camera')));
        return 'Activities synced: ${activities.map((a) => a['title']).join(', ')}';
      },
    );

    await runCase(
      id: 'TC-S1-011',
      feature: 'Home upcoming plans',
      steps: 'Fetch all destinations and filter planned destinations.',
      expected: 'The new destination appears as an upcoming planned item.',
      body: () async {
        final planned = (await DestinationService.fetchDestinations())
            .where((d) => d['status'] == 'planned')
            .toList();
        expect(planned.any((d) => d['id'] == destinationId), isTrue);
        return 'Upcoming plans include $uniqueDestinationName';
      },
    );

    await runCase(
      id: 'TC-S1-012',
      feature: 'Destination detail',
      steps: 'Fetch destination detail by ID.',
      expected: 'The detail response contains the created destination fields.',
      body: () async {
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['place_name'], uniqueDestinationName);
        expect(destination['status'], 'planned');
        return 'Loaded detail for ${destination['place_name']}';
      },
    );

    await runCase(
      id: 'TC-S1-013',
      feature: 'Edit plan',
      steps: 'Update the destination name, memo, date/time, and budget.',
      expected: 'The destination detail reflects the edited plan.',
      body: () async {
        uniqueDestinationName = '$uniqueDestinationName Edited';
        visitDateTime = visitDateTime.add(const Duration(days: 1, hours: 2));
        await DestinationService.updateDestinationPlan(
          destinationId: destinationId,
          placeName: uniqueDestinationName,
          address: 'Monas edited address, Jakarta, Indonesia',
          placeId: 'sprint1-edited',
          latitude: -6.176,
          longitude: 106.828,
          visitDateTime: visitDateTime,
          memo: 'Edited Sprint 1 automated test memo',
          budget: 225000,
        );
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['place_name'], uniqueDestinationName);
        expect(destination['memo'], 'Edited Sprint 1 automated test memo');
        expect((destination['budget'] as num).toInt(), 225000);
        return 'Edited destination now named $uniqueDestinationName';
      },
    );

    await runCase(
      id: 'TC-S1-014',
      feature: 'Complete destination',
      steps: 'Mark the destination as completed.',
      expected: 'Destination status changes to completed.',
      body: () async {
        await DestinationService.completeDestination(
          destinationId: destinationId,
          completedNote: 'Sprint 1 memory note',
          rating: 5,
        );
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['status'], 'completed');
        expect(destination['completed_at'], isNotNull);
        return 'Destination marked completed at ${destination['completed_at']}';
      },
    );

    await runCase(
      id: 'TC-S1-015',
      feature: 'Rating',
      steps: 'Read the completed destination rating.',
      expected: 'The saved rating is 5.',
      body: () async {
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['rating'], 5);
        return 'Rating saved as ${destination['rating']}';
      },
    );

    await runCase(
      id: 'TC-S1-016',
      feature: 'Memory note',
      steps: 'Read the completed destination memory note.',
      expected: 'The saved memory note is present.',
      body: () async {
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['completed_note'], 'Sprint 1 memory note');
        return 'Memory note saved: ${destination['completed_note']}';
      },
    );

    await runCase(
      id: 'TC-S1-017',
      feature: 'History completed memories',
      steps: 'Fetch all destinations and filter completed memories.',
      expected: 'The completed destination appears in history.',
      body: () async {
        final completed = (await DestinationService.fetchDestinations())
            .where((d) => d['status'] == 'completed')
            .toList();
        expect(completed.any((d) => d['id'] == destinationId), isTrue);
        return 'History includes completed memory $uniqueDestinationName';
      },
    );

    await runCase(
      id: 'TC-S1-018',
      feature: 'Budget Insights',
      steps: 'Fetch destinations with budgets and calculate key insight inputs.',
      expected:
          'Budget data includes the completed test destination and supports summary calculations.',
      body: () async {
        final destinations = await DestinationService.fetchDestinations();
        final withBudgets = destinations.where((d) => d['budget'] != null);
        expect(withBudgets.any((d) => d['id'] == destinationId), isTrue);
        final total = withBudgets.fold<double>(0, (sum, d) {
          final budget = d['budget'];
          final value =
              budget is num ? budget.toDouble() : double.parse(budget.toString());
          return sum + value;
        });
        expect(total, greaterThanOrEqualTo(225000));
        return 'Budget insight source data contains ${withBudgets.length} budgeted destinations; total=$total';
      },
    );
  });
}

Future<String> _ensureDedicatedAccount(SupabaseClient client) async {
  await client.auth.signOut();

  try {
    await AuthService.login(email: _testEmail, password: _testPassword);
    await _ensureProfile(client);
    return 'login';
  } on AuthException catch (error) {
    final message = error.message.toLowerCase();
    if (!message.contains('invalid login credentials')) rethrow;
  }

  try {
    await AuthService.register(
      fullName: _testFullName,
      gender: _testGender,
      email: _testEmail,
      password: _testPassword,
    );
    if (AuthService.currentUser == null) {
      await AuthService.login(email: _testEmail, password: _testPassword);
    }
    await _ensureProfile(client);
    return 'register';
  } on AuthException catch (error) {
    final message = error.message.toLowerCase();
    if (!message.contains('already') && !message.contains('registered')) {
      rethrow;
    }
    await AuthService.login(email: _testEmail, password: _testPassword);
    await _ensureProfile(client);
    return 'existing-account-login';
  }
}

Future<void> _ensureProfile(SupabaseClient client) async {
  final user = AuthService.currentUser;
  if (user == null) throw StateError('Dedicated test user is not logged in.');

  final existing = await client
      .from('profiles')
      .select('username, username_changed_at, username_change_count')
      .eq('user_id', user.id)
      .maybeSingle();

  final username = (existing?['username'] as String?)?.trim();
  final resolvedUsername = username == null || username.isEmpty
      ? 'wtgotester${DateTime.now().millisecondsSinceEpoch % 100000}'
      : username;

  if (existing != null) {
    await client.from('profiles').update({
      'full_name': _testFullName,
      'gender': _testGender,
      'email': _testEmail,
      'username': resolvedUsername,
    }).eq('user_id', user.id);
  } else {
    await client.from('profiles').insert({
      'user_id': user.id,
      'full_name': _testFullName,
      'gender': _testGender,
      'email': _testEmail,
      'username': resolvedUsername,
      'username_changed_at': null,
      'username_change_count': 0,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}

Future<String> _ensureUsername(SupabaseClient client) async {
  await _ensureProfile(client);
  final profile = await AuthService.getUserProfile();
  final username = profile['username']?.toString().trim() ?? '';
  if (username.isEmpty) {
    throw StateError('Profile username is empty.');
  }
  return username;
}

Future<void> _writeSummary(List<SprintTestResult> results) async {
  final buffer = StringBuffer()
    ..writeln('# Sprint 1 Automated Testing Summary')
    ..writeln()
    ..writeln('Test account: $_testEmail')
    ..writeln('Generated: ${DateTime.now().toUtc().toIso8601String()} UTC')
    ..writeln()
    ..writeln('| Test case ID | Feature | Steps | Expected result | Actual result | Status |')
    ..writeln('| --- | --- | --- | --- | --- | --- |');

  for (final result in results) {
    buffer.writeln(
      '| ${_md(result.id)} | ${_md(result.feature)} | ${_md(result.steps)} | '
      '${_md(result.expected)} | ${_md(result.actual)} | ${_md(result.status)} |',
    );
  }

  if (results.isEmpty) {
    buffer.writeln('| N/A | Sprint 1 | Test run did not start | Results are recorded | No results recorded | FAIL |');
  }

  await File('TESTING_SPRINT_1.md').writeAsString(buffer.toString());
}

String _md(String value) {
  return value.replaceAll('|', r'\|').replaceAll('\n', '<br>');
}
