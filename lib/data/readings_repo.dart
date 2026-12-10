import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_helpers.dart';

/// Текущие показания (`sensor_readings`) и история (`readings_history`) в Supabase.
class ReadingsRepo {
  SupabaseClient get _client => Supabase.instance.client;

  /// Возвращает `greenhouse_id` текущего авторизованного пользователя.
  Future<String?> getGreenhouseId() => getCurrentGreenhouseId();

  /// Мгновенное обновление текущих показаний через Supabase Realtime.
  Stream<Map<String, dynamic>?> watchCurrentReadings() {
    return Stream.fromFuture(getGreenhouseId()).asyncExpand((greenhouseId) {
      if (greenhouseId == null) return Stream.value(null);
      return _client
          .from('sensor_readings')
          .stream(primaryKey: ['id'])
          .eq('greenhouse_id', greenhouseId)
          .map((rows) => rows.isEmpty ? null : _mapCurrent(rows.first));
    });
  }

  /// Совместимость с текущими экранами.
  Stream<Map<String, dynamic>?> watchCurrent() => watchCurrentReadings();

  /// Загружает историю показаний из `readings_history` за последние [hours] часов.
  Future<List<Map<String, dynamic>>> fetchHistory({int hours = 168}) async {
    final greenhouseId = await getGreenhouseId();
    if (greenhouseId == null) return const [];

    final fromIso =
        DateTime.now().toUtc().subtract(Duration(hours: hours)).toIso8601String();

    final rows = await _client
        .from('readings_history')
        .select('air_temp, air_humidity, soil_moisture, light, recorded_at')
        .eq('greenhouse_id', greenhouseId)
        .gte('recorded_at', fromIso)
        .order('recorded_at', ascending: false);

    return rows.map(_mapHistoryRow).toList();
  }

  /// Стрим истории за последние [hours] часов (новые сверху), возвращает `DateTime`.
  Stream<List<Map<String, dynamic>>> watchHistory({int hours = 168}) =>
      Stream.fromFuture(fetchHistory(hours: hours));

  Map<String, dynamic> _mapCurrent(Map<String, dynamic> row) => {
        'airTemp': row['air_temp'],
        'airHumidity': row['air_humidity'],
        'soilMoisture': row['soil_moisture'],
        'light': row['light'],
        'updatedAt': parseDateTime(row['updated_at']),
      };

  Map<String, dynamic> _mapHistoryRow(Map<String, dynamic> row) => {
        'airTemp': row['air_temp'],
        'airHumidity': row['air_humidity'],
        'soilMoisture': row['soil_moisture'],
        'light': row['light'],
        'timestamp': parseDateTime(row['recorded_at']) ?? DateTime.now(),
      };
}
