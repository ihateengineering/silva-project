import 'package:supabase_flutter/supabase_flutter.dart';

/// Возвращает `id` первой теплицы текущего авторизованного пользователя или `null`.
Future<String?> getCurrentGreenhouseId() async {
  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) return null;

  final row = await client
      .from('greenhouses')
      .select('id')
      .eq('user_id', uid)
      .limit(1)
      .maybeSingle();

  return row?['id'] as String?;
}

/// Возвращает `id` теплицы текущего пользователя или выбрасывает исключение.
Future<String> requireGreenhouseId() async {
  final id = await getCurrentGreenhouseId();
  if (id == null) {
    throw StateError('Теплица не найдена. Выполните вход в аккаунт.');
  }
  return id;
}

/// Безопасно парсит дату из ISO-строки или `DateTime`.
DateTime? parseDateTime(dynamic value) {
  if (value is DateTime) return value.toLocal();
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  return null;
}
