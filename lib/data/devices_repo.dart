import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_helpers.dart';

const deviceIds = ['irrigation', 'ventilation', 'light'];

/// Исключение при управлении устройствами или режимом теплицы.
class DeviceOperationException implements Exception {
  final String message;
  const DeviceOperationException(this.message);

  @override
  String toString() => message;
}

/// Устройства теплицы (`devices`) и режим работы (`settings.is_auto_mode`) в Supabase.
class DevicesRepo {
  SupabaseClient get _client => Supabase.instance.client;

  String? _cachedUid;
  String? _cachedGreenhouseId;

  Future<String?> _getGreenhouseId() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      _cachedUid = null;
      _cachedGreenhouseId = null;
      return null;
    }
    if (_cachedUid == uid && _cachedGreenhouseId != null) {
      return _cachedGreenhouseId;
    }
    final id = await getCurrentGreenhouseId();
    _cachedUid = uid;
    _cachedGreenhouseId = id;
    return id;
  }

  /// Realtime-стрим списка устройств текущей теплицы.
  Stream<List<Map<String, dynamic>>> watchDevices() {
    return Stream.fromFuture(_getGreenhouseId()).asyncExpand((greenhouseId) {
      if (greenhouseId == null) return Stream.value(const []);
      return _client
          .from('devices')
          .stream(primaryKey: ['id'])
          .eq('greenhouse_id', greenhouseId)
          .map((rows) {
            final list = rows.map(_mapDevice).toList();
            list.sort((a, b) {
              final ia = deviceIds.indexOf(a['deviceKey'] as String? ?? '');
              final ib = deviceIds.indexOf(b['deviceKey'] as String? ?? '');
              return ia.compareTo(ib);
            });
            return list;
          });
    });
  }

  /// Быстрое переключение устройства (`is_on` и `updated_at`) по UUID или `device_key`.
  /// При ошибке сети/БД выбрасывает [DeviceOperationException], чтобы UI откатил свитч.
  Future<void> toggleDevice(String deviceId, bool newState) async {
    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final payload = {'is_on': newState, 'updated_at': nowIso};

      if (deviceIds.contains(deviceId)) {
        final greenhouseId = await _requireGreenhouseId();
        await _client
            .from('devices')
            .update(payload)
            .eq('greenhouse_id', greenhouseId)
            .eq('device_key', deviceId)
            .timeout(const Duration(seconds: 4));
      } else {
        await _client
            .from('devices')
            .update(payload)
            .eq('id', deviceId)
            .timeout(const Duration(seconds: 4));
      }
    } on TimeoutException {
      throw const DeviceOperationException(
        'Превышено время ожидания ответа от сервера',
      );
    } on SocketException {
      throw const DeviceOperationException('Нет подключения к интернету');
    } on PostgrestException catch (e) {
      throw DeviceOperationException('Ошибка базы данных: ${e.message}');
    } catch (e) {
      if (e is DeviceOperationException) rethrow;
      throw const DeviceOperationException('Не удалось переключить устройство');
    }
  }

  /// Переключает режим работы теплицы (`manual` / `auto`) в `settings.is_auto_mode`.
  Future<void> setAutoMode(bool isAuto) async {
    try {
      final greenhouseId = await _requireGreenhouseId();
      await _client
          .from('settings')
          .update({
            'is_auto_mode': isAuto,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('greenhouse_id', greenhouseId)
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      throw const DeviceOperationException(
        'Превышено время ожидания ответа от сервера',
      );
    } on SocketException {
      throw const DeviceOperationException('Нет подключения к интернету');
    } on PostgrestException catch (e) {
      throw DeviceOperationException('Ошибка базы данных: ${e.message}');
    } catch (e) {
      if (e is DeviceOperationException) rethrow;
      throw const DeviceOperationException('Не удалось сменить режим работы');
    }
  }

  // --- Совместимость со старым ControlScreen до его обновления на шаге 7 ---
  Stream<Map<String, Map<String, dynamic>>> watchAll() =>
      watchDevices().map((list) => {
            for (final d in list)
              if (d['deviceKey'] != null) d['deviceKey'] as String: d,
          });

  Future<void> setState(String id, bool on) => toggleDevice(id, on);

  Future<void> setModeForAll(String mode) => setAutoMode(mode == 'auto');

  Future<String> _requireGreenhouseId() async {
    final id = await _getGreenhouseId();
    if (id == null) {
      throw const DeviceOperationException('Теплица не найдена');
    }
    return id;
  }

  Map<String, dynamic> _mapDevice(Map<String, dynamic> row) => {
        'id': row['id'],
        'deviceKey': row['device_key'],
        'isOn': row['is_on'] == true,
        'state': row['is_on'] == true,
        'mode': row['mode'] ?? 'manual',
        'updatedAt': parseDateTime(row['updated_at']),
      };
}
