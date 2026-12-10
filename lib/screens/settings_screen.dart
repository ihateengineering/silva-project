import 'package:material_ui/material_ui.dart';
import '../data/auth_service.dart';
import '../data/settings_repo.dart';
import '../models/thresholds.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  static final _repo = SettingsRepo();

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
                              Expanded(
                                child: Text(
                                  paramLabels[p]!,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                onPressed: () async {
                  await AuthService().signOut();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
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
