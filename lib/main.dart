import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/auth_service.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  runApp(const SilvaApp());
}

class SilvaApp extends StatelessWidget {
  const SilvaApp({super.key});
  static final _auth = AuthService();

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Silva',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: StreamBuilder<AuthState>(
          stream: _auth.authStateChanges,
          builder: (context, snap) {
            final session = snap.data?.session ?? _auth.currentSession;
            return session != null ? const AppShell() : const LoginScreen();
          },
        ),
      );
}
