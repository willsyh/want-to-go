import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class DestinationService {
  DestinationService._();

  static final _client = SupabaseService.client;

  static Future<List<Map<String, dynamic>>> fetchDestinations() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    debugPrint('Fetching destinations for current user id: ${user.id}');

    try {
      final result = await _client
          .from('destinations')
          .select(
            'id, place_name, address, latitude, longitude, place_id, visit_date, visit_datetime, status, rating, budget, created_at',
          )
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      final destinations = List<Map<String, dynamic>>.from(result);
      debugPrint('Destinations query result: $destinations');
      debugPrint('Number of destinations loaded: ${destinations.length}');
      return destinations;
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase destinations fetch failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Destinations fetch failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> fetchDestinationById(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    debugPrint('Fetching destination detail id=$id for user id: ${user.id}');

    try {
      final result = await _client
          .from('destinations')
          .select(
            'id, user_id, place_name, address, latitude, longitude, place_id, visit_date, visit_datetime, memo, budget, status, completed_at, completed_note, completed_photo_url, rating',
          )
          .eq('id', id)
          .eq('user_id', user.id)
          .single();

      debugPrint('Destination detail query result: $result');
      return Map<String, dynamic>.from(result);
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase destination detail fetch failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Destination detail fetch failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> fetchActivities({
    required String destinationId,
  }) async {
    debugPrint('Fetching activities for destination_id=$destinationId');

    try {
      final result = await _client
          .from('activities')
          .select('id, destination_id, title, sort_order, is_completed')
          .eq('destination_id', destinationId)
          .order('sort_order', ascending: true);

      final activities = List<Map<String, dynamic>>.from(result);
      debugPrint('Activities query result: $activities');
      debugPrint('Number of activities loaded: ${activities.length}');
      return activities;
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase activities fetch failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Activities fetch failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> updateActivityCompletion({
    required String activityId,
    required bool isCompleted,
  }) async {
    debugPrint(
      'Updating activity id=$activityId is_completed=$isCompleted',
    );

    try {
      await _client.from('activities').update({
        'is_completed': isCompleted,
      }).eq('id', activityId);
      debugPrint('Activity completion update succeeded id=$activityId');
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase activity completion update failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Activity completion update failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> markDestinationCompleted(String destinationId) async {
    await completeDestination(destinationId: destinationId);
  }

  static Future<String> uploadCompletedPhoto({
    required String destinationId,
    required Uint8List bytes,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    final path = '${user.id}/$destinationId.jpg';
    debugPrint('Uploading completed photo to destination-memories/$path');

    try {
      await _client.storage.from('destination-memories').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
      final publicUrl =
          _client.storage.from('destination-memories').getPublicUrl(path);
      debugPrint('Completed photo upload succeeded: $publicUrl');
      return publicUrl;
    } on StorageException catch (error, stackTrace) {
      debugPrint(
        'Supabase completed photo upload failed: '
        'message=${error.message}, statusCode=${error.statusCode}, '
        'error=$error',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Completed photo upload failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> completeDestination({
    required String destinationId,
    String? completedNote,
    String? completedPhotoUrl,
    int? rating,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    final updateData = {
      'status': 'completed',
      'completed_at': DateTime.now().toUtc().toIso8601String(),
      'completed_note': completedNote,
      'completed_photo_url': completedPhotoUrl,
      'rating': rating,
    };

    debugPrint('Completing destination id=$destinationId data=$updateData');

    try {
      await _client
          .from('destinations')
          .update(updateData)
          .eq('id', destinationId)
          .eq('user_id', user.id);
      debugPrint('Destination complete update succeeded id=$destinationId');
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase destination complete update failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Destination complete update failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> updateDestinationPlan({
    required String destinationId,
    required String placeName,
    required String address,
    required String? placeId,
    required double? latitude,
    required double? longitude,
    required DateTime visitDateTime,
    String? memo,
    double? budget,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    final updateData = {
      'place_name': placeName,
      'address': address,
      'place_id': placeId,
      'latitude': latitude,
      'longitude': longitude,
      'visit_date': visitDateTime.toIso8601String().split('T')[0],
      'visit_datetime': visitDateTime.toUtc().toIso8601String(),
      'memo': memo,
      'budget': budget,
    };

    debugPrint('Updating destination plan id=$destinationId data=$updateData');

    try {
      await _client
          .from('destinations')
          .update(updateData)
          .eq('id', destinationId)
          .eq('user_id', user.id);
      debugPrint('Destination plan update succeeded id=$destinationId');
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase destination plan update failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Destination plan update failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> syncActivities({
    required String destinationId,
    required List<Map<String, dynamic>> activities,
    required List<String> deletedActivityIds,
  }) async {
    debugPrint(
      'Syncing activities for destination_id=$destinationId '
      'activities=$activities deleted=$deletedActivityIds',
    );

    try {
      for (final activityId in deletedActivityIds) {
        await _client.from('activities').delete().eq('id', activityId);
      }

      for (var index = 0; index < activities.length; index++) {
        final activity = activities[index];
        final title = activity['title']?.toString().trim() ?? '';
        if (title.isEmpty) continue;

        final payload = {
          'destination_id': destinationId,
          'title': title,
          'sort_order': index + 1,
          'is_completed': activity['is_completed'] == true,
        };
        final activityId = activity['id']?.toString();

        if (activityId == null || activityId.isEmpty) {
          await _client.from('activities').insert(payload);
        } else {
          await _client.from('activities').update(payload).eq('id', activityId);
        }
      }

      debugPrint('Activities sync succeeded for destination_id=$destinationId');
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase activities sync failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Activities sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Creates a new destination in the `destinations` table.
  ///
  /// Required fields: [placeName], [address], [visitDateTime].
  /// Optional fields: [memo], [budget].
  static Future<String> createDestination({
    required String placeName,
    required String address,
    required String? placeId,
    required double? latitude,
    required double? longitude,
    required DateTime visitDateTime,
    String? memo,
    double? budget,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    final destination = {
      'user_id': user.id,
      'place_name': placeName,
      'address': address,
      'place_id': placeId,
      'latitude': latitude,
      'longitude': longitude,
      'visit_date': visitDateTime.toIso8601String().split('T')[0],
      'visit_datetime': visitDateTime.toUtc().toIso8601String(),
      'memo': memo,
      'budget': budget,
      'status': 'planned',
    };

    debugPrint('Inserting destination: $destination');

    try {
      final insertedDestination = await _client
          .from('destinations')
          .insert(destination)
          .select('id')
          .single();
      final destinationId = insertedDestination['id'] as String;
      debugPrint(
        'Destination insert succeeded for user_id=${user.id}, '
        'destination_id=$destinationId',
      );
      return destinationId;
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase destination insert failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Destination insert failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Deletes a destination and its associated activities.
  ///
  /// Attempts to delete activities first (in case ON DELETE CASCADE is not
  /// configured), then deletes the destination row itself.
  static Future<void> deleteDestination({
    required String destinationId,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    debugPrint('Deleting destination id=$destinationId for user id=${user.id}');

    try {
      // Delete activities first to handle tables without CASCADE.
      await _client
          .from('activities')
          .delete()
          .eq('destination_id', destinationId);
      debugPrint('Activities deleted for destination_id=$destinationId');

      // Delete the destination row.
      await _client
          .from('destinations')
          .delete()
          .eq('id', destinationId)
          .eq('user_id', user.id);
      debugPrint('Destination deleted id=$destinationId');
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase destination delete failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Destination delete failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> createActivities({
    required String destinationId,
    required List<String> items,
  }) async {
    final activities = <Map<String, dynamic>>[];

    for (var index = 0; index < items.length; index++) {
      final title = items[index].trim();
      if (title.isEmpty) continue;

      activities.add({
        'destination_id': destinationId,
        'title': title,
        'sort_order': index + 1,
      });
    }

    if (activities.isEmpty) return;

    debugPrint('Inserting activities: $activities');

    try {
      await _client.from('activities').insert(activities);
      debugPrint(
        'Activities insert succeeded for destination_id=$destinationId, '
        'count=${activities.length}',
      );
    } on PostgrestException catch (error) {
      debugPrint(
        'Supabase activities insert failed: '
        'message=${error.message}, code=${error.code}, '
        'details=${error.details}, hint=${error.hint}',
      );
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Activities insert failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }
}
