import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'package:app/models/auth_user.dart';
import 'package:app/screens/event_card_preview_screen.dart';
import 'package:app/screens/events_screen.dart';
import 'package:app/screens/gallery_screen.dart';
import 'package:app/screens/login_screen.dart';
import 'package:app/screens/profile_screen.dart';
import 'package:app/screens/register_screen.dart';
import 'package:app/screens/reminders_screen.dart';
import 'package:app/screens/start_screen.dart';
import 'package:app/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // La URL y la publishable key no van escritas en el código (AD-04): se
  // leen de las variables que se pasan al correr la app, con
  // --dart-define-from-file=env.json. Ver el README.
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    throw StateError(
      'Faltan SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY. Corre la app con '
      '--dart-define-from-file=env.json (ver el README).',
    );
  }

  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);

  runApp(const PeewahApp());
}

class PeewahApp extends StatelessWidget {
  const PeewahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Recomendador de Eventos Peewah',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: '/',
      routes: {
        '/': (context) => const StartScreen(),
        '/login': (context) => const LoginScreen(),
        '/registro': (context) => const RegisterScreen(),
        '/eventos': (context) => EventsScreen(
          user: ModalRoute.of(context)!.settings.arguments as AuthUser,
        ),
        '/perfil': (context) => ProfileScreen(
          user: ModalRoute.of(context)!.settings.arguments as AuthUser,
        ),
        '/recordatorios': (context) {
          final args =
              ModalRoute.of(context)!.settings.arguments as RemindersArgs;
          return RemindersScreen(
            user: args.user,
            event: args.event,
            service: args.service,
          );
        },
        '/galeria': (context) => const GalleryScreen(),
        '/vista-previa/tarjeta': (_) => const EventCardPreview(),
      },
    );
  }
}