import 'package:material_ui/material_ui.dart';
import '../data/devices_repo.dart';
import '../data/settings_repo.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  final _devicesRepo = DevicesRepo();
  final _settingsRepo = SettingsRepo();

  final Set<String> _pendingDevices = {};
  final Map<String, bool> _optimisticStates = {};
  bool _pendingMode = false;
  bool? _optimisticAutoMode;
  String? _lastConfirmation;

  static const _deviceMeta = {
    'irrigation': (
      title: 'Полив',
      onLabel: 'Капельный полив включён',
      offLabel: 'Капельный полив выключен',
      icon: Icons.water_drop_outlined,
    ),
    'ventilation': (
      title: 'Вентиляция',
      onLabel: 'Вентиляция включена',
      offLabel: 'Вентиляция выключена',
      icon: Icons.air,
    ),
    'light': (
      title: 'Освещение',
      onLabel: 'Освещение включено',
      offLabel: 'Освещение выключено',
      icon: Icons.lightbulb_outline,
    ),
  };

  Future<void> _onToggleDevice(
    Map<String, dynamic> device,
    bool newState,
  ) async {
    final key = device['deviceKey'] as String? ?? '';
    final id = (device['id'] as String?) ?? key;
    if (key.isEmpty || _pendingDevices.contains(key)) return;

    final meta = _deviceMeta[key];
    final sw = Stopwatch()..start();

    setState(() {
      _pendingDevices.add(key);
      _optimisticStates[key] = newState;
    });

    try {
      await _devicesRepo.toggleDevice(id, newState);
      sw.stop();
      if (!mounted) return;

      final msg = meta != null
          ? (newState ? meta.onLabel : meta.offLabel)
          : (newState ? 'Устройство включено' : 'Устройство выключено');
      final sec = (sw.elapsedMilliseconds / 1000).toStringAsFixed(1);

      setState(() {
        _pendingDevices.remove(key);
        _optimisticStates.remove(key);
        _lastConfirmation = '$msg · команда выполнена за $sec с';
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.forest,
            duration: const Duration(seconds: 2),
          ),
        );
    } catch (e) {
      sw.stop();
      if (!mounted) return;
      setState(() {
        _pendingDevices.remove(key);
        _optimisticStates.remove(key);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
    }
  }

  Future<void> _onModeChanged(bool isAuto) async {
    if (_pendingMode) return;
    setState(() {
      _pendingMode = true;
      _optimisticAutoMode = isAuto;
    });
    try {
      await _devicesRepo.setAutoMode(isAuto);
      if (!mounted) return;
      setState(() {
        _pendingMode = false;
        _optimisticAutoMode = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isAuto ? 'Включён автоматический режим' : 'Включён ручной режим',
            ),
            backgroundColor: AppColors.forest,
            duration: const Duration(seconds: 2),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pendingMode = false;
        _optimisticAutoMode = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Не удалось сменить режим: $e'),
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        title: const Text(
          'Управление',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [BellButton()],
      ),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: _settingsRepo.watch(),
        builder: (context, sSnap) {
          final isAuto = _optimisticAutoMode ??
              (sSnap.data?['isAutoMode'] == true);

          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: _devicesRepo.watchDevices(),
            builder: (context, dSnap) {
              if (dSnap.hasError) return ErrorBox(dSnap.error!);
              if (dSnap.connectionState == ConnectionState.waiting &&
                  !dSnap.hasData) {
                return const Loader();
              }
              final devices = dSnap.data ?? const [];
              if (devices.isEmpty) {
                return const EmptyBox(
                  'Устройств нет. Выполните вход или проверьте базу.',
                );
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  _ModeSelector(
                    isAuto: isAuto,
                    busy: _pendingMode,
                    onChanged: _onModeChanged,
                  ),
                  const SizedBox(height: 16),
                  for (final device in devices)
                    _DeviceCard(
                      title: _deviceMeta[device['deviceKey']]?.title ??
                          (device['deviceKey']?.toString() ?? 'Устройство'),
                      icon: _deviceMeta[device['deviceKey']]?.icon ??
                          Icons.power_settings_new,
                      isOn: _optimisticStates[device['deviceKey']] ??
                          (device['isOn'] == true),
                      isPending:
                          _pendingDevices.contains(device['deviceKey']),
                      disabled: isAuto,
                      onChanged: (v) => _onToggleDevice(device, v),
                    ),
                  if (isAuto)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.sage.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.auto_mode, color: AppColors.forest, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'В автоматическом режиме устройствами управляют правила.',
                              style: TextStyle(
                                color: AppColors.forest,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_lastConfirmation != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.sage,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.forest.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            color: AppColors.forest,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _lastConfirmation!,
                              style: const TextStyle(
                                color: AppColors.forest,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final bool isAuto;
  final bool busy;
  final ValueChanged<bool> onChanged;

  const _ModeSelector({
    required this.isAuto,
    required this.busy,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.forest.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          _ModeTab(
            label: 'Ручной',
            selected: !isAuto,
            onTap: busy ? null : () => onChanged(false),
          ),
          _ModeTab(
            label: 'Авто',
            selected: isAuto,
            onTap: busy ? null : () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.forest,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isOn;
  final bool isPending;
  final bool disabled;
  final ValueChanged<bool> onChanged;

  const _DeviceCard({
    required this.title,
    required this.icon,
    required this.isOn,
    required this.isPending,
    required this.disabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = isOn ? const Color(0xFFF0F7F2) : Colors.white;
    final badgeBg = isOn
        ? AppColors.forest.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.06);
    final badgeFg = isOn ? AppColors.forest : Colors.black54;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isOn
              ? AppColors.forest.withValues(alpha: 0.35)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isOn
                  ? AppColors.forest
                  : AppColors.sage.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isOn ? Colors.white : AppColors.forest,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isPending
                        ? 'Сохраняем…'
                        : (isOn ? 'Включено' : 'Выключено'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: badgeFg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isPending)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.forest,
                ),
              ),
            )
          else
            Switch(
              value: isOn,
              activeTrackColor: AppColors.forest,
              activeThumbColor: Colors.white,
              onChanged: disabled ? null : onChanged,
            ),
        ],
      ),
    );
  }
}
