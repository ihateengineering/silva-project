import 'package:material_ui/material_ui.dart';
import '../data/devices_repo.dart';
import '../widgets/common.dart';

class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});
  static final _repo = DevicesRepo();

  static const _names = {
    'irrigation': 'Полив',
    'ventilation': 'Проветривание',
    'light': 'Освещение',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Управление'), actions: const [BellButton()]),
      body: StreamBuilder<Map<String, Map<String, dynamic>>>(
        stream: _repo.watchAll(),
        builder: (context, snap) {
          if (snap.hasError) return ErrorBox(snap.error!);
          if (snap.connectionState == ConnectionState.waiting) return const Loader();
          final devices = snap.data ?? {};
          if (devices.isEmpty) {
            return const EmptyBox('Устройств нет. Заполните базу в Настройках.');
          }
          final mode = (devices['irrigation']?['mode'] as String?) ?? 'manual';
          final isAuto = mode == 'auto';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'manual', label: Text('Ручной')),
                  ButtonSegment(value: 'auto', label: Text('Авто')),
                ],
                selected: {mode},
                onSelectionChanged: (s) => _repo.setModeForAll(s.first),
              ),
              const SizedBox(height: 16),
              for (final id in deviceIds)
                Panel(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_names[id]!),
                    subtitle: Text(devices[id]?['state'] == true ? 'Включено' : 'Выключено'),
                    value: devices[id]?['state'] == true,
                    onChanged: isAuto ? null : (v) => _repo.setState(id, v),
                  ),
                ),
              if (isAuto)
                const Text('В автоматическом режиме устройствами управляют правила.'),
            ],
          );
        },
      ),
    );
  }
}
