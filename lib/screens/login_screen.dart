import 'package:material_ui/material_ui.dart';
import '../data/auth_service.dart';
import '../theme.dart';
import 'app_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthService();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  void _openApp() => Navigator.of(context)
      .pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));

  Future<void> _login() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.signIn(_email.text, _password.text);
      if (mounted) _openApp();
    } catch (_) {
      if (mounted) setState(() => _error = 'Неверный логин или пароль');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.local_florist, size: 72, color: AppColors.forest),
                const SizedBox(height: 8),
                Text('Silva',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.forest, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Вход'),
                const SizedBox(height: 32),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _field('Логин (email)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: _field('Пароль'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppColors.amber)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _login,
                    child: Text(_busy ? 'Входим…' : 'Войти'),
                  ),
                ),
                const SizedBox(height: 12),
                // Только для недели 3: пока вход не доделан (неделя 4)
                TextButton(
                  onPressed: _openApp,
                  child: const Text('Продолжить без входа (тест)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      );
}
