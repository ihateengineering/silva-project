import 'package:material_ui/material_ui.dart';
import '../data/readings_repo.dart';
import '../data/settings_repo.dart';
import '../models/thresholds.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Неделя 3: история показывается списком. Графики (M6) — на неделе 5.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _readings = ReadingsRepo();
  final _settings = SettingsRepo();
  bool _week = true;
  late Stream<List<Map<String, dynamic>>> _history = _readings.watchHistory(hours: 168);
  late final Stream<Map<String, dynamic>?> _settingsStream = _settings.watch();

  void _setPeriod(bool week) {
    setState(() {
      _week = week;
      _history = _readings.watchHistory(hours: week ? 168 : 24);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('История'), actions: const [BellButton()]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('День')),
                ButtonSegment(value: true, label: Text('Неделя')),
              ],
              selected: {_week},
              onSelectionChanged: (s) => _setPeriod(s.first),
            ),
          ),
          Expanded(
            child: StreamBuilder<Map<String, dynamic>?>(
              stream: _settingsStream,
              builder: (context, sSnap) {
                final th = Thresholds.fromSettings(sSnap.data);
                return StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _history,
                  builder: (context, snap) {
                    if (snap.hasError) return ErrorBox(snap.error!);
                    if (!snap.hasData) return const Loader();
                    final rows = snap.data!;
                    if (rows.isEmpty) return const EmptyBox('За этот период записей нет.');
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: rows.length + 1,
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text('Записей: ${rows.length}. Оранжевым отмечены значения вне нормы.'),
                          );
                        }
                        return _Row(rows[i - 1], th);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final Map<String, dynamic> r;
  final Thresholds th;
  const _Row(this.r, this.th);

  @override
  Widget build(BuildContext context) {
    final ts = r['timestamp'];
    final d = ts is DateTime ? ts : DateTime.now();
    final label = '${two(d.day)}.${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
    Widget cell(String p, String short) {
      final v = r[p];
      final bad = v is num && th.isOutside(p, v);
      return Expanded(
        child: Text(
          '$short ${v ?? '—'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: bad ? AppColors.amber : null,
            fontWeight: bad ? FontWeight.bold : null,
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          cell('airTemp', 'T'),
          cell('airHumidity', 'В'),
          cell('soilMoisture', 'П'),
        ],
      ),
    );
  }
}
