import 'package:material_ui/material_ui.dart';
import '../data/settings_repo.dart';
import '../data/wiki_repo.dart';
import '../models/thresholds.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CropScreen extends StatefulWidget {
  final String cropId;
  const CropScreen({super.key, required this.cropId});
  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  static const _stageOrder = ['seedling', 'flowering', 'fruiting'];
  final _wiki = WikiRepo();
  late final Stream<Map<String, dynamic>?> _stream = _wiki.watchCrop(widget.cropId);
  String _stage = 'flowering';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _stream,
      builder: (context, snap) {
        final crop = snap.data;
        return Scaffold(
          appBar: AppBar(title: Text('${crop?['name'] ?? 'Культура'}')),
          body: Builder(builder: (_) {
            if (snap.hasError) return ErrorBox(snap.error!);
            if (crop == null) return const Loader();
            final stages = Map<String, dynamic>.from(crop['stages'] as Map);
            final available = _stageOrder.where(stages.containsKey).toList();
            if (!available.contains(_stage)) _stage = available.first;
            final st = Map<String, dynamic>.from(stages[_stage] as Map);
            final th = Map<String, dynamic>.from(st['thresholds'] as Map);
            final tips = List<String>.from(st['tips'] as List? ?? []);
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SegmentedButton<String>(
                  segments: [
                    for (final s in available)
                      ButtonSegment(
                        value: s,
                        label: Text(
                          '${(stages[s] as Map)['label']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  selected: {_stage},
                  onSelectionChanged: (s) => setState(() => _stage = s.first),
                ),
                const SizedBox(height: 16),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Условия: ${st['label']}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      for (final p in paramKeys)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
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
                              Text(
                                '${(th[p] as Map)['min']}–${(th[p] as Map)['max']} ${paramUnits[p]}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (tips.isNotEmpty)
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Советы', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        for (final t in tips) Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(t),
                        ),
                        Text('Источник: ${crop['source'] ?? '—'}',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.forest),
                  onPressed: () async {
                    try {
                      await SettingsRepo().applyCrop(widget.cropId, _stage, th);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Пороги применены')));
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Не удалось сохранить: $e')));
                      }
                    }
                  },
                  child: const Text('Применить пороги для культуры'),
                ),
              ],
            );
          }),
        );
      },
    );
  }
}
