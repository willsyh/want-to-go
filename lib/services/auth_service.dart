import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Handles all Supabase authentication operations for Want To Go.
///
/// Responsibilities:
///   - Sign up new users via Supabase Auth.
///   - Insert supplementary profile data (full_name, gender) into the
///     `profiles` table immediately after a successful sign-up.
///
/// Future methods (to be added in later PBIs):
///   - signIn()
///   - signOut()
///   - getCurrentUser()
class AuthService {
  AuthService._(); // prevent instantiation

  static final _client = SupabaseService.client;

  // ── Registration ──────────────────────────────────────────────────────────

  /// Creates a new user account in Supabase Auth and inserts a profile row.
  ///
  /// Steps:
  ///   1. Call [supabase.auth.signUp] with [email] and [password].
  ///   2. On success, upsert a row into the `profiles` table containing
  ///      [fullName], [gender], [email], and [createdAt].
  ///
  /// Throws an [AuthException] if Supabase Auth rejects the request (e.g.
  /// email already registered), or a [PostgrestException] for database errors,
  /// or a generic [Exception] for network/unexpected failures.
  ///
  /// Parameters:
  ///   [fullName]  – The user's full display name.
  ///   [gender]    – 'male' or 'female' (used for budget-visibility in future PBIs).
  ///   [email]     – The user's email address.
  ///   [password]  – The user's chosen password (min. 6 chars).
  static Future<void> register({
    required String fullName,
    required String gender,
    required String email,
    required String password,
  }) async {
    // ── Step 1: Create user in Supabase Auth ──────────────────────────────
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        // store in auth.users metadata as well for easy access
        'full_name': fullName,
        'gender': gender,
      },
    );

    final userId = response.user?.id;
    if (userId == null) {
      // signUp returned without an error but also without a user –
      // this can happen when email confirmation is required.
      throw Exception(
        'Registration submitted. Please check your email to confirm your account.',
      );
    }

    // ── Step 2: Insert profile into `profiles` table ──────────────────────
    // Schema (create this table in Supabase before testing):
    //
    //   create table profiles (
    //     user_id    uuid primary key references auth.users(id) on delete cascade,
    //     full_name  text        not null,
    //     gender     text        not null,
    //     email      text        not null,
    //     created_at timestamptz not null default now()
    //   );
    //
    //   -- Row-Level Security: each user can only read/write their own row.
    //   alter table profiles enable row level security;
    //   create policy "Users manage own profile"
    //     on profiles for all using (auth.uid() = user_id);
    // Generate a unique username based on the full name.
    String baseName = fullName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (baseName.isEmpty) baseName = 'user';
    String randomDigits = (Random().nextInt(9000) + 1000).toString(); // 1000 to 9999
    String username = '$baseName$randomDigits';
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await _client.from('profiles').upsert({
      'user_id': userId,
      'full_name': fullName,
      'gender': gender,
      'email': email,
      'username': username,
      'username_changed_at': null,
      'username_change_count': 0,
      'created_at': nowIso,
    });
  }

  // ── Login ─────────────────────────────────────────────────────────────────

  /// Authenticates a user with Supabase Auth using email and password.
  ///
  /// Throws an [AuthException] on invalid credentials or an [Exception] on
  /// network failure.
  static Future<void> login({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // ── Session & Profile ─────────────────────────────────────────────────────

  /// Returns the currently authenticated Supabase user, or null if logged out.
  static User? get currentUser => _client.auth.currentUser;

  /// Signs out the current user.
  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Fetches the profile data for the currently logged-in user from the `profiles` table.
  /// Throws an exception if the user is not logged in or the profile cannot be found.
  static Future<Map<String, dynamic>> getUserProfile() async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in.');

    return await _client
        .from('profiles')
        .select()
        .eq('user_id', user.id)
        .single();
  }

  /// Updates the currently logged-in user's full name in the `profiles` table.
  static Future<void> updateProfile({required String fullName}) async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in.');

    await _client.from('profiles').update({
      'full_name': fullName,
    }).eq('user_id', user.id);
  }

  /// Checks if a username is available.
  static Future<bool> isUsernameAvailable(String username) async {
    final data = await _client
        .from('profiles')
        .select('username')
        .eq('username', username)
        .maybeSingle();
    return data == null;
  }

  /// Updates the currently logged-in user's username.
  static Future<void> updateUsername({
    required String username,
    required int currentChangeCount,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in.');

    await _client.from('profiles').update({
      'username': username,
      'username_changed_at': DateTime.now().toUtc().toIso8601String(),
      'username_change_count': currentChangeCount + 1,
    }).eq('user_id', user.id);
  }
}

// ── Friendly error messages ────────────────────────────────────────────────────

/// Converts a raw Supabase / network exception into a user-friendly string.
///
/// Used by the UI layer so that raw technical messages never reach the user.
String friendlyAuthError(Object error) {
  if (error is AuthException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('already registered') ||
        msg.contains('already exists') ||
        msg.contains('user already')) {
      return 'This email is already registered. Please log in instead.';
    }
    if (msg.contains('invalid email')) {
      return 'The email address you entered is not valid.';
    }
    if (msg.contains('invalid login credentials')) {
      return 'Invalid email or password.';
    }
    if (msg.contains('password')) {
      return 'Password is too weak. Please choose a stronger password.';
    }
    return 'Authentication error: ${error.message}';
  }

  if (error is PostgrestException) {
    if (error.code == '23505') {
      // unique-constraint violation on profiles table
      return 'An account with this email already exists.';
    }
    return 'Database error. Please try again later.';
  }

  final msg = error.toString().toLowerCase();
  if (msg.contains('socketexception') ||
      msg.contains('network') ||
      msg.contains('connection')) {
    return 'No internet connection. Please check your network and try again.';
  }

  return 'An unexpected error occurred. Please try again.';
}
