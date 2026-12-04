import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wanttogo/pages/login_page.dart';
import 'package:wanttogo/pages/register_page.dart';

Future<void> _pumpPage(WidgetTester tester, Widget page) async {
  // Wide viewport: the test font (Ahem) is much wider than real fonts.
  tester.view.physicalSize = const Size(2400, 2556);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: page));
}

void main() {
  group('Login form', () {
    testWidgets('typing the email does not flag the untouched password',
        (tester) async {
      await _pumpPage(tester, const LoginPage());
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'andi@example.com');
      await tester.pump();
      expect(find.text('Password is required'), findsNothing);
    });

    testWidgets('submitting empty shows errors, then they update live',
        (tester) async {
      await _pumpPage(tester, const LoginPage());
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();
      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'andi@example.com');
      await tester.pump();
      expect(find.text('Email is required'), findsNothing);
      expect(find.text('Password is required'), findsOneWidget);
    });
  });

  group('Register form', () {
    testWidgets('typing the name does not flag the other empty fields',
        (tester) async {
      await _pumpPage(tester, const RegisterPage());
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Full Name'), 'Andi Pratama');
      await tester.pump();
      expect(find.text('Email is required'), findsNothing);
      expect(find.text('Password is required'), findsNothing);
      expect(find.text('Confirm password is required'), findsNothing);
    });

    testWidgets('submitting empty shows errors, then they update live',
        (tester) async {
      await _pumpPage(tester, const RegisterPage());
      final button = find.widgetWithText(ElevatedButton, 'Register');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Please select your gender'), findsOneWidget);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Full Name'), 'Andi Pratama');
      await tester.pump();
      expect(find.text('Full name is required'), findsNothing);
      expect(find.text('Email is required'), findsOneWidget);
    });
  });
}
