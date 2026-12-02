import 'package:material_ui/material_ui.dart';
import '../data/readings_repo.dart';
import '../models/thresholds.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  static final _repo = ReadingsRepo();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Здравствуй, Аманда!'),
        actions: const [BellButton()],
      ),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: _repo.watchCurrent(),
        builder: (context, snap) {
          if (snap.hasError) return ErrorBox(snap.error!);
          if (snap.connectionState == ConnectionState.waiting) return const Loader();
          final d = snap.data;
          if (d == null) {
            return const EmptyBox(
                'В базе пока нет данных. Откройте Настройки и нажмите «Заполнить тестовыми данными».');
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Моя теплица',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.forest, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Panel(
                color: AppColors.forest,
                child: Text(updatedText(d['updatedAt']),
                    style: const TextStyle(color: Colors.white)),
              ),
              Row(children: [
                Expanded(child: _Tile('airTemp', d['airTemp'])),
                const SizedBox(width: 12),
                Expanded(child: _Tile('light', d['light'])),
              ]),
              Row(children: [
                Expanded(child: _Tile('soilMoisture', d['soilMoisture'])),
                const SizedBox(width: 12),
                Expanded(child: _Tile('airHumidity', d['airHumidity'])),
              ]),
            ],
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String param;
  final dynamic value;
  const _Tile(this.param, this.value);

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(paramLabels[param]!, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 6),
          Text('${value ?? '—'} ${paramUnits[param]}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.forest, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
