import 'package:material_ui/material_ui.dart';
import '../data/auth_service.dart';
import '../data/readings_repo.dart';
import '../data/settings_repo.dart';
import '../models/thresholds.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  static final _readingsRepo = ReadingsRepo();
  static final _settingsRepo = SettingsRepo();
  static final _auth = AuthService();

  String _greetingName() {
    final raw = _auth.currentUser?.userMetadata?['name'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return 'Фермер';
  }

  String _formatUpdated(dynamic value) {
    final dt = value is DateTime ? value : null;
    if (dt == null) return 'Обновлено: —';
    final time = '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
    final diff = DateTime.now().difference(dt);
    final ago = diff.inSeconds < 60
        ? '${diff.inSeconds.clamp(0, 59)} с назад'
        : diff.inMinutes < 60
            ? '${diff.inMinutes} мин назад'
            : diff.inHours < 24
                ? '${diff.inHours} ч назад'
                : '${diff.inDays} дн назад';
    return 'Обновлено: $time · $ago';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.forest, width: 1.8),
              ),
              child: const Icon(
                Icons.local_florist_outlined,
                size: 18,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Здравствуй, ${_greetingName()}!',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: const [BellButton()],
      ),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: _settingsRepo.watch(),
        builder: (context, sSnap) {
          final settings = sSnap.data;
          final thresholds = Thresholds.fromSettings(settings);

          return StreamBuilder<Map<String, dynamic>?>(
            stream: _readingsRepo.watchCurrentReadings(),
            builder: (context, rSnap) {
              if (rSnap.hasError) return ErrorBox(rSnap.error!);
              if (rSnap.connectionState == ConnectionState.waiting &&
                  !rSnap.hasData) {
                return const Loader();
              }

              final d = rSnap.data;
              if (d == null) {
                return const EmptyBox(
                  'Данных теплицы пока нет. Проверьте подключение к базе.',
                );
              }

              final hasAlert = paramKeys.any((p) {
                final v = d[p];
                return v is num && thresholds.isOutside(p, v);
              });

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  Text(
                    'Моя теплица',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.forest,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 14),
                  _DashboardCard(
                    hasAlert: hasAlert,
                    updatedLabel: _formatUpdated(d['updatedAt']),
                    readings: d,
                    thresholds: thresholds,
                  ),
                  const SizedBox(height: 12),
                  _InfoStrip(
                    title: 'Культура: ${_cropTitle(settings?['cropId'])}',
                    subtitle: 'Стадия: ${_stageTitle(settings?['stage'])}',
                    icon: Icons.eco_outlined,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  String _cropTitle(dynamic cropId) {
    switch (cropId) {
      case 'tomato':
        return 'Томаты';
      case 'cucumber':
        return 'Огурцы';
      default:
        return cropId?.toString() ?? 'Не выбрана';
    }
  }

  String _stageTitle(dynamic stage) {
    switch (stage) {
      case 'seedling':
        return 'Рассада';
      case 'flowering':
        return 'Цветение';
      case 'fruiting':
        return 'Плодоношение';
      default:
        return stage?.toString() ?? '—';
    }
  }
}

class _DashboardCard extends StatelessWidget {
  final bool hasAlert;
  final String updatedLabel;
  final Map<String, dynamic> readings;
  final Thresholds thresholds;

  const _DashboardCard({
    required this.hasAlert,
    required this.updatedLabel,
    required this.readings,
    required this.thresholds,
  });

  @override
  Widget build(BuildContext context) {
    final bannerColor = hasAlert ? AppColors.amber : AppColors.forest;
    final statusText = hasAlert ? 'Требуется внимание!' : 'Всё хорошо!';

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: bannerColor,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      hasAlert
                          ? Icons.warning_amber_rounded
                          : Icons.check_circle_outline,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      statusText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  updatedLabel,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: AppColors.cream,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MetricCell(
                        icon: Icons.thermostat_outlined,
                        label: 'Температура',
                        value: readings['airTemp'],
                        unit: paramUnits['airTemp']!,
                        isAlert: _isOutside('airTemp'),
                        prefixPlus: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCell(
                        icon: Icons.wb_sunny_outlined,
                        label: 'Свет',
                        value: readings['light'],
                        unit: paramUnits['light']!,
                        isAlert: _isOutside('light'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCell(
                        icon: Icons.water_drop_outlined,
                        label: 'Влажность почвы',
                        value: readings['soilMoisture'],
                        unit: paramUnits['soilMoisture']!,
                        isAlert: _isOutside('soilMoisture'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCell(
                        icon: Icons.air,
                        label: 'Влажность воздуха',
                        value: readings['airHumidity'],
                        unit: paramUnits['airHumidity']!,
                        isAlert: _isOutside('airHumidity'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isOutside(String key) {
    final v = readings[key];
    return v is num && thresholds.isOutside(key, v);
  }
}

class _MetricCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final dynamic value;
  final String unit;
  final bool isAlert;
  final bool prefixPlus;

  const _MetricCell({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.isAlert,
    this.prefixPlus = false,
  });

  @override
  Widget build(BuildContext context) {
    final valueColor = isAlert ? AppColors.amber : AppColors.forest;
    final formattedValue = value == null
        ? '—'
        : (prefixPlus && value is num && value > 0 ? '+$value' : '$value');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.forest.withValues(alpha: 0.75)),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '$formattedValue $unit',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _InfoStrip extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _InfoStrip({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.forest),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
