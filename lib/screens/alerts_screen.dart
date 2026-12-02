import 'package:material_ui/material_ui.dart';
import '../data/readings_repo.dart';
import '../data/settings_repo.dart';
import '../models/thresholds.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Оповещения считаются «на лету»: текущие показания сравниваются с порогами.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Оповещения')),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: SettingsRepo().watch(),
        builder: (context, sSnap) {
          return StreamBuilder<Map<String, dynamic>?>(
            stream: ReadingsRepo().watchCurrent(),
            builder: (context, rSnap) {
              if (sSnap.hasError) return ErrorBox(sSnap.error!);
              if (rSnap.hasError) return ErrorBox(rSnap.error!);
              if (!sSnap.hasData && !rSnap.hasData) return const Loader();
              final th = Thresholds.fromSettings(sSnap.data);
              final cur = rSnap.data ?? {};
              final alerts = <Widget>[];
              for (final p in paramKeys) {
                final v = cur[p];
                if (v is num && th.isOutside(p, v)) {
                  final r = th.ranges[p]!;
                  alerts.add(Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Внимание',
                            style: TextStyle(
                                color: AppColors.amber, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('${paramLabels[p]}: $v ${paramUnits[p]}',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text('Норма: ${r.min}–${r.max} ${paramUnits[p]}'),
                      ],
                    ),
                  ));
                }
              }
              if (alerts.isEmpty) {
                return const EmptyBox('Все показатели в норме.');
              }
              return ListView(padding: const EdgeInsets.all(16), children: alerts);
            },
          );
        },
      ),
    );
  }
}
