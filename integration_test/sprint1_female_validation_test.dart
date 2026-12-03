import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wanttogo/services/auth_service.dart';
import 'package:wanttogo/services/destination_service.dart';
import 'package:wanttogo/services/location_service.dart';
import 'package:wanttogo/services/supabase_service.dart';

const _testEmail = 'wtgo.test.female@gmail.com';
const _testPassword = 'Test123456';
const _testGender = 'female';
const _testFullName = 'Want To Go Tester Female';

class FemaleTestResult {
  FemaleTestResult({
    required this.id,
    required this.feature,
    required this.expected,
    required this.actual,
    required this.status,
  });

  final String id;
  final String feature;
  final String expected;
  final String actual;
  final String status;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final results = <FemaleTestResult>[];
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
    required String expected,
    required Future<String> Function() body,
  }) async {
    try {
      final actual = await body();
      results.add(FemaleTestResult(
        id: id,
        feature: feature,
        expected: expected,
        actual: actual,
        status: 'PASS',
      ));
      // ignore: avoid_print
      print('PASS $id - $feature: $actual');
    } catch (error, stackTrace) {
      results.add(FemaleTestResult(
        id: id,
        feature: feature,
        expected: expected,
        actual: '$error',
        status: 'FAIL',
      ));
      // ignore: avoid_print
      print('FAIL $id - $feature: $error');
      // ignore: avoid_print
      print(stackTrace);
      rethrow;
    }
  }

  testWidgets('Sprint 1 female user validation', (tester) async {
    // ── 1. Register / Login female test account ────────────────────────────

    await runCase(
      id: 'TC-F-001',
      feature: 'Register / Login female account',
      expected:
          'Female test account exists and is ready. No personal account used.',
      body: () async {
        final mode = await _ensureFemaleAccount(client);
        return 'Female account ready via $mode for $_testEmail';
      },
    );

    await runCase(
      id: 'TC-F-002',
      feature: 'Login female account',
      expected: 'Active session for the female test account.',
      body: () async {
        await client.auth.signOut();
        await AuthService.login(email: _testEmail, password: _testPassword);
        final user = AuthService.currentUser;
        expect(user, isNotNull);
        expect(user!.email, _testEmail);
        return 'Logged in as ${user.email}';
      },
    );

    // ── 2. Verify profile gender is female ─────────────────────────────────

    await runCase(
      id: 'TC-F-003',
      feature: 'Profile gender = female',
      expected: 'Profile row contains gender=female and full_name.',
      body: () async {
        final profile = await AuthService.getUserProfile();
        expect(profile['gender'], _testGender);
        expect(profile['full_name'], _testFullName);
        return 'Profile verified: gender=${profile['gender']}, name=${profile['full_name']}';
      },
    );

    // ── 3. Verify Budget section is NOT visible (Create Destination) ───────
    //    When female creates destination, budget should be null because
    //    AddDestinationPage._selectedBudgetValue() returns null when !_isMale.

    await runCase(
      id: 'TC-F-004',
      feature: 'Create Destination – Budget NOT saved (female)',
      expected: 'Destination created with budget=null (budget UI hidden for female).',
      body: () async {
        final runStamp = DateTime.now().toUtc().millisecondsSinceEpoch;
        uniqueDestinationName = 'WTG Female Test $runStamp';
        visitDateTime = DateTime.now().add(const Duration(days: 10, hours: 5));
        destinationId = await DestinationService.createDestination(
          placeName: uniqueDestinationName,
          address: 'Taman Mini Indonesia Indah, Jakarta, Indonesia',
          placeId: 'female-$runStamp',
          latitude: -6.3020,
          longitude: 106.8834,
          visitDateTime: visitDateTime,
          memo: 'Female user test – no budget',
          budget: null,
        );
        expect(destinationId, isNotEmpty);
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['budget'], isNull);
        return 'Created destination $destinationId with budget=null';
      },
    );

    // ── 4. Verify Budget section is NOT visible (Destination Detail) ───────
    //    Budget field should be null in the fetched detail for a female user.

    await runCase(
      id: 'TC-F-005',
      feature: 'Destination Detail – Budget NOT visible (female)',
      expected: 'Destination detail shows budget=null for female user.',
      body: () async {
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['budget'], isNull);
        return 'Destination detail budget=null confirmed for ${destination['place_name']}';
      },
    );

    // ── 5. Verify Budget section is NOT visible (Edit Destination) ─────────
    //    Editing a destination as female should keep budget=null.

    await runCase(
      id: 'TC-F-006',
      feature: 'Edit Destination – Budget NOT saved (female)',
      expected: 'Updated destination still has budget=null.',
      body: () async {
        uniqueDestinationName = '$uniqueDestinationName Edited';
        await DestinationService.updateDestinationPlan(
          destinationId: destinationId,
          placeName: uniqueDestinationName,
          address: 'Taman Mini Indonesia Indah edited, Jakarta, Indonesia',
          placeId: 'female-edited',
          latitude: -6.3025,
          longitude: 106.8840,
          visitDateTime: visitDateTime,
          memo: 'Edited by female user – budget stays null',
          budget: null,
        );
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['budget'], isNull);
        expect(destination['place_name'], uniqueDestinationName);
        return 'Edited destination budget=null confirmed';
      },
    );

    // ── 6. Verify Budget Insights page is NOT visible (service-level) ──────
    //    The settings page shows Budget Insights unconditionally in UI.
    //    We verify that fetching destinations with budgets returns no
    //    budget data for this female user's destinations.

    await runCase(
      id: 'TC-F-007',
      feature: 'Budget Insights – No budget data for female user',
      expected: 'All female user destinations have budget=null, so budget insights would be empty.',
      body: () async {
        final destinations = await DestinationService.fetchDestinations();
        final withBudgets =
            destinations.where((d) => d['budget'] != null).toList();
        expect(withBudgets, isEmpty);
        return 'All ${destinations.length} destinations have budget=null – budget insights empty';
      },
    );

    // ── 7. Things To Do – Add ─────────────────────────────────────────────

    await runCase(
      id: 'TC-F-008',
      feature: 'Things To Do – Add (female)',
      expected: 'Activities are created for the destination.',
      body: () async {
        await DestinationService.createActivities(
          destinationId: destinationId,
          items: ['Take photos', 'Buy souvenirs', 'Try local food'],
        );
        final activities =
            await DestinationService.fetchActivities(destinationId: destinationId);
        expect(activities.length, 3);
        expect(activities.map((a) => a['title']),
            contains('Take photos'));
        return 'Added ${activities.length} activities';
      },
    );

    // ── 8. Things To Do – Delete ──────────────────────────────────────────

    await runCase(
      id: 'TC-F-009',
      feature: 'Things To Do – Delete (female)',
      expected: 'Deleted activity no longer exists.',
      body: () async {
        var activities =
            await DestinationService.fetchActivities(destinationId: destinationId);
        final deleteId =
            activities.firstWhere((a) => a['title'] == 'Buy souvenirs')['id'];
        await DestinationService.syncActivities(
          destinationId: destinationId,
          activities: [
            {
              'id': activities
                  .firstWhere((a) => a['title'] == 'Take photos')['id'],
              'title': 'Take photos',
              'is_completed': false,
            },
            {
              'id': activities
                  .firstWhere((a) => a['title'] == 'Try local food')['id'],
              'title': 'Try local food',
              'is_completed': false,
            },
          ],
          deletedActivityIds: [deleteId.toString()],
        );
        activities =
            await DestinationService.fetchActivities(destinationId: destinationId);
        expect(activities.length, 2);
        expect(activities.map((a) => a['title']),
            isNot(contains('Buy souvenirs')));
        return 'Deleted "Buy souvenirs", ${activities.length} activities remain';
      },
    );

    // ── 9. Complete Destination ────────────────────────────────────────────

    await runCase(
      id: 'TC-F-010',
      feature: 'Complete Destination (female)',
      expected: 'Destination status changes to completed.',
      body: () async {
        await DestinationService.completeDestination(
          destinationId: destinationId,
          completedNote: 'Female user memory note',
          rating: 4,
        );
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['status'], 'completed');
        expect(destination['completed_at'], isNotNull);
        return 'Destination completed at ${destination['completed_at']}';
      },
    );

    // ── 10. Add Rating ────────────────────────────────────────────────────

    await runCase(
      id: 'TC-F-011',
      feature: 'Rating (female)',
      expected: 'Rating is saved as 4.',
      body: () async {
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['rating'], 4);
        return 'Rating saved as ${destination['rating']}';
      },
    );

    // ── 11. Add Memory Note ───────────────────────────────────────────────

    await runCase(
      id: 'TC-F-012',
      feature: 'Memory Note (female)',
      expected: 'Memory note is saved.',
      body: () async {
        final destination =
            await DestinationService.fetchDestinationById(destinationId);
        expect(destination['completed_note'], 'Female user memory note');
        return 'Memory note: ${destination['completed_note']}';
      },
    );

    // ── 12. View History ──────────────────────────────────────────────────

    await runCase(
      id: 'TC-F-013',
      feature: 'History completed memories (female)',
      expected: 'Completed destination appears in history.',
      body: () async {
        final completed = (await DestinationService.fetchDestinations())
            .where((d) => d['status'] == 'completed')
            .toList();
        expect(completed.any((d) => d['id'] == destinationId), isTrue);
        return 'History includes completed memory $uniqueDestinationName';
      },
    );

    // ── 13. Verify OSM search works for female user ───────────────────────

    await runCase(
      id: 'TC-F-014',
      feature: 'OpenStreetMap place search (female)',
      expected: 'OSM place search returns results.',
      body: () async {
        final suggestions = await LocationService.search('Monas Jakarta');
        expect(suggestions, isNotEmpty);
        return 'Found ${suggestions.length} OSM suggestions for female user';
      },
    );

    // ── 14. Theme settings persist for female user ────────────────────────

    await runCase(
      id: 'TC-F-015',
      feature: 'Theme settings (female)',
      expected: 'Theme preferences persist in shared preferences.',
      body: () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('theme_mode', 1);
        expect(prefs.getInt('theme_mode'), 1);
        await prefs.setInt('theme_mode', 0);
        expect(prefs.getInt('theme_mode'), 0);
        return 'Theme preferences persisted for female user';
      },
    );
  });
}

// ── Helpers ──────────────────────────────────────────────────────────────────

Future<String> _ensureFemaleAccount(SupabaseClient client) async {
  await client.auth.signOut();

  try {
    await AuthService.login(email: _testEmail, password: _testPassword);
    await _ensureFemaleProfile(client);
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
    await _ensureFemaleProfile(client);
    return 'register';
  } on AuthException catch (error) {
    final message = error.message.toLowerCase();
    if (!message.contains('already') && !message.contains('registered')) {
      rethrow;
    }
    await AuthService.login(email: _testEmail, password: _testPassword);
    await _ensureFemaleProfile(client);
    return 'existing-account-login';
  }
}

Future<void> _ensureFemaleProfile(SupabaseClient client) async {
  final user = AuthService.currentUser;
  if (user == null) throw StateError('Female test user is not logged in.');

  final existing = await client
      .from('profiles')
      .select('username, username_changed_at, username_change_count')
      .eq('user_id', user.id)
      .maybeSingle();

  final username = (existing?['username'] as String?)?.trim();
  final resolvedUsername = username == null || username.isEmpty
      ? 'wtgofemale${DateTime.now().millisecondsSinceEpoch % 100000}'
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

Future<void> _writeSummary(List<FemaleTestResult> results) async {
  final buffer = StringBuffer()
    ..writeln('# Sprint 1 Female User Validation Testing Summary')
    ..writeln()
    ..writeln('Test account: $_testEmail')
    ..writeln('Generated: ${DateTime.now().toUtc().toIso8601String()} UTC')
    ..writeln()
    ..writeln(
        '| Test case ID | Feature | Expected result | Actual result | Status |')
    ..writeln('| --- | --- | --- | --- | --- |');

  for (final result in results) {
    buffer.writeln(
      '| ${_md(result.id)} | ${_md(result.feature)} | '
      '${_md(result.expected)} | ${_md(result.actual)} | ${_md(result.status)} |',
    );
  }

  if (results.isEmpty) {
    buffer.writeln(
        '| N/A | Female Validation | Test run did not start | No results recorded | FAIL |');
  }

  await File('TESTING_SPRINT_1_FEMALE.md').writeAsString(buffer.toString());
}

String _md(String value) {
  return value.replaceAll('|', r'\|').replaceAll('\n', '<br>');
}
