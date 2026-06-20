import 'package:supabase_flutter/supabase_flutter.dart';

/// Provides centralised Supabase access for the Want To Go application.
///
/// Usage:
///   1. Call [SupabaseService.initialize] once inside `main()` before `runApp`.
///   2. Access the client anywhere with [SupabaseService.client].
///
/// Replace [_supabaseUrl] and [_supabaseAnonKey] with your real project
/// credentials from the Supabase dashboard:
///   https://supabase.com/dashboard/project/<your-project>/settings/api
class SupabaseService {
  SupabaseService._(); // prevent instantiation

  // ── Project credentials ──────────────────────────────────────────────────
  // TODO: Replace these placeholder values with your real Supabase credentials
  //       before running the app against a live project.
  //
  //       Where to find them:
  //         Supabase Dashboard → Project → Settings → API
  //           • Project URL  → paste as _supabaseUrl
  //           • anon public  → paste as _supabaseAnonKey
  static const String _supabaseUrl = 'https://oiiyoambxzmsovvaqpmm.supabase.co';
  static const String _supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9paXlvYW1ieHptc292dmFxcG1tIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODE5NTgwMTcsImV4cCI6MjA5NzUzNDAxN30.04wJ0jKjug-ya8L-MnyizeyrM385RI5h6yvJoSNCxC0';

  // ── Initialisation ────────────────────────────────────────────────────────
  /// Initialises the Supabase client.
  ///
  /// Must be called once in `main()` after [WidgetsFlutterBinding.ensureInitialized]
  /// and before [runApp].
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: _supabaseUrl,
      anonKey: _supabaseAnonKey,
    );
  }

  // ── Client accessor ───────────────────────────────────────────────────────
  /// The initialised [SupabaseClient].
  ///
  /// Use this to interact with the Supabase database and auth services.
  /// Example:
  ///   ```dart
  ///   final user = SupabaseService.client.auth.currentUser;
  ///   ```
  static SupabaseClient get client => Supabase.instance.client;
}
