import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'firebase_options.dart'; // создаётся командой `flutterfire configure`, в git не попадает
import 'screens/login_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SilvaApp());
}

class SilvaApp extends StatelessWidget {
  const SilvaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Silva',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const LoginScreen(),
      );
}
