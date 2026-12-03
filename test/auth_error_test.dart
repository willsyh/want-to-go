import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wanttogo/services/auth_service.dart';

void main() {
  test('friendlyAuthError maps invalid credentials', () {
    final message = friendlyAuthError(
      const AuthException('Invalid login credentials'),
    );

    expect(message, 'Invalid email or password.');
  });
}
