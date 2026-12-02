import 'package:material_ui/material_ui.dart';
import '../data/auth_service.dart';
import '../data/seed_service.dart';
import '../data/settings_repo.dart';
import '../models/thresholds.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  static final _repo = SettingsRepo();

  Future<void> _seed(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Заполнить базу?'),
        content: const Text(
            'Тестовые данные перезапишут readings, devices, settings, history, crops и articles.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Заполнить')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await SeedService().run();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Тестовые данные записаны')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки'), actions: const [BellButton()]),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: _repo.watch(),
        builder: (context, snap) {
          if (snap.hasError) return ErrorBox(snap.error!);
          if (snap.connectionState == ConnectionState.waiting) return const Loader();
          final s = snap.data;
          final th = Thresholds.fromSettings(s);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Моя теплица', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text('Культура: ${s?['cropId'] ?? '—'}'),
                    Text('Стадия: ${s?['stage'] ?? '—'}'),
                  ],
                ),
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Пороги оповещений',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    if (th.ranges.isEmpty) const Text('Пороги не заданы.'),
                    for (final p in paramKeys)
                      if (th.ranges[p] != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(paramLabels[p]!),
                              Text('${th.ranges[p]!.min}–${th.ranges[p]!.max} ${paramUnits[p]}'),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
              const Text('Редактирование порогов будет на неделе 5.'),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => _seed(context),
                child: const Text('Заполнить тестовыми данными'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  await AuthService().signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
                  }
                },
                child: const Text('Выйти из аккаунта'),
              ),
            ],
          );
        },
      ),
    );
  }
}
