import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_helpers.dart';

/// Настройки теплицы пользователя в таблице `settings` (Supabase).
class SettingsRepo {
  SupabaseClient get _client => Supabase.instance.client;

  Stream<Map<String, dynamic>?> watch() {
    return Stream.fromFuture(getCurrentGreenhouseId()).asyncExpand((greenhouseId) {
      if (greenhouseId == null) return Stream.value(null);
      return _client
          .from('settings')
          .stream(primaryKey: ['id'])
          .eq('greenhouse_id', greenhouseId)
          .map((rows) => rows.isEmpty ? null : _mapSettings(rows.first));
    });
  }

  /// «Применить пороги для культуры».
  Future<void> applyCrop(
    String cropId,
    String stage,
    Map<String, dynamic> thresholds,
  ) async {
    final greenhouseId = await requireGreenhouseId();
    final uid = _client.auth.currentUser!.id;
    await _client.from('settings').upsert(
      {
        'greenhouse_id': greenhouseId,
        'user_id': uid,
        'crop_id': cropId,
        'stage': stage,
        'thresholds': thresholds,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'greenhouse_id',
    );
  }

  /// Обновляет только пороги оповещений и автоматики.
  Future<void> updateThresholds(Map<String, dynamic> thresholds) async {
    final greenhouseId = await requireGreenhouseId();
    await _client
        .from('settings')
        .update({
          'thresholds': thresholds,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('greenhouse_id', greenhouseId);
  }

  Map<String, dynamic> _mapSettings(Map<String, dynamic> row) => {
        'isAutoMode': row['is_auto_mode'] == true,
        'cropId': row['crop_id'],
        'stage': row['stage'],
        'thresholds': row['thresholds'],
        'schedule': row['schedule'],
        'units': row['units'],
        'updatedAt': parseDateTime(row['updated_at']),
      };
}
