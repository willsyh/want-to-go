import 'supabase_service.dart';
import 'auth_service.dart';

class DestinationService {
  DestinationService._();

  static final _client = SupabaseService.client;

  /// Creates a new destination in the `destinations` table.
  ///
  /// Required fields: [placeName], [visitDate].
  /// Optional fields: [memo], [budget].
  static Future<void> createDestination({
    required String placeName,
    required DateTime visitDate,
    String? memo,
    double? budget,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) throw Exception('User not logged in.');

    await _client.from('destinations').insert({
      'user_id': user.id,
      'place_name': placeName,
      'visit_date': visitDate.toIso8601String().split('T')[0], // YYYY-MM-DD
      'memo': memo,
      'budget': budget,
      'status': 'planned',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
