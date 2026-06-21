import 'package:flutter/material.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';
import 'pages/splash_page.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/home_page.dart';
import 'pages/profile_page.dart';
import 'pages/add_destination_page.dart';
import 'pages/destination_detail_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Supabase.
  // Replace placeholder credentials in lib/services/supabase_service.dart
  // with your real project URL and anon key before going live.
  await SupabaseService.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Want To Go',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashPage(),
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/home': (context) => const HomePage(),
        '/profile': (context) => const ProfilePage(),
        '/add-destination': (context) => const AddDestinationPage(),
        '/destination-detail': (context) {
          final destinationId =
              ModalRoute.of(context)!.settings.arguments as String;
          return DestinationDetailPage(destinationId: destinationId);
        },
      },
    );
  }
}
