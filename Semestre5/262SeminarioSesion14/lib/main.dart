import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:track_app/screens/add_track_screen.dart';
import 'package:track_app/screens/home_screen.dart';
import 'package:track_app/screens/login_screen.dart';
import 'package:track_app/screens/profile_screen.dart';
import 'package:track_app/screens/signup_screen.dart';
import 'package:track_app/screens/track_detail_screen.dart';
import 'package:track_app/services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://abcdefghijklmnopqrst.supabase.co',
    publishableKey: 'sb_publishable_...',
  );
  runApp(const App());
}

/// Root of the app, with the route table.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tracks',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
      initialRoute: AuthService().isLoggedIn() ? '/home' : '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/home': (context) => const HomeScreen(),
        '/track': (context) => const TrackDetailScreen(),
        '/add-track': (context) => const AddTrackScreen(),
        '/profile': (context) => const ProfileScreen(),
      },
    );
  }
}
