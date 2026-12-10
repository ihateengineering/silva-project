import 'dart:io';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Исключение авторизации с понятным сообщением для пользователя.
class AppAuthException implements Exception {
  final String message;
  const AppAuthException(this.message);

  @override
  String toString() => message;
}

/// Вход, регистрация, выход и создание стартовой теплицы через Supabase Auth.
class AuthService {
  SupabaseClient get _client => Supabase.instance.client;
  GoTrueClient get _auth => _client.auth;

  User? get currentUser => _auth.currentUser;
  Session? get currentSession => _auth.currentSession;

  /// Стрим изменений состояния авторизации для переключения LoginScreen <-> AppShell.
  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

  Future<void> signIn(String email, String password) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      throw const AppAuthException('Заполните все поля');
    }

    try {
      await _auth.signInWithPassword(email: trimmedEmail, password: password);
    } on AuthException catch (e) {
      throw AppAuthException(_translateAuthError(e.message));
    } on SocketException {
      throw const AppAuthException('Ошибка сети');
    } catch (e) {
      if (_isNetworkError(e)) {
        throw const AppAuthException('Ошибка сети');
      }
      throw const AppAuthException('Не удалось выполнить вход');
    }
  }

  Future<bool> signUp(String email, String password, String name) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.isEmpty || trimmedEmail.isEmpty || password.isEmpty) {
      throw const AppAuthException('Заполните все поля');
    }

    try {
      final res = await _auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {'name': trimmedName},
      );

      final user = res.user;
      if (user != null && res.session != null) {
        await _createStarterGreenhouse(user.id, trimmedName);
        return true;
      }
      return false;
    } on AuthException catch (e) {
      throw AppAuthException(_translateAuthError(e.message));
    } on SocketException {
      throw const AppAuthException('Ошибка сети');
    } catch (e) {
      if (_isNetworkError(e)) {
        throw const AppAuthException('Ошибка сети');
      }
      throw AppAuthException('Не удалось завершить регистрацию: $e');
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> _createStarterGreenhouse(String userId, String ownerName) async {
    final existing = await _client
        .from('greenhouses')
        .select('id')
        .eq('user_id', userId)
        .limit(1);
    if (existing.isNotEmpty) return;

    final greenhouse = await _client
        .from('greenhouses')
        .insert({
          'user_id': userId,
          'name': 'Теплица ($ownerName)',
        })
        .select('id')
        .single();

    final greenhouseId = greenhouse['id'] as String;
    final now = DateTime.now().toUtc();
    final nowIso = now.toIso8601String();

    await _client.from('sensor_readings').insert({
      'greenhouse_id': greenhouseId,
      'user_id': userId,
      'air_temp': 24.6,
      'air_humidity': 68.0,
      'soil_moisture': 41.0,
      'light': 12400,
      'updated_at': nowIso,
    });

    await _client.from('devices').insert([
      {
        'greenhouse_id': greenhouseId,
        'user_id': userId,
        'device_key': 'irrigation',
        'is_on': true,
        'mode': 'manual',
        'updated_at': nowIso,
      },
      {
        'greenhouse_id': greenhouseId,
        'user_id': userId,
        'device_key': 'ventilation',
        'is_on': false,
        'mode': 'manual',
        'updated_at': nowIso,
      },
      {
        'greenhouse_id': greenhouseId,
        'user_id': userId,
        'device_key': 'light',
        'is_on': false,
        'mode': 'manual',
        'updated_at': nowIso,
      },
    ]);

    await _client.from('settings').insert({
      'greenhouse_id': greenhouseId,
      'user_id': userId,
      'is_auto_mode': false,
      'crop_id': 'tomato',
      'stage': 'flowering',
      'thresholds': {
        'airTemp': {'min': 12, 'max': 35},
        'airHumidity': {'min': 50, 'max': 85},
        'soilMoisture': {'min': 30, 'max': 70},
        'light': {'min': 5000, 'max': 40000},
      },
      'schedule': {
        'days': [1, 2, 3, 5, 6],
        'start': '07:00',
        'end': '19:00',
        'durationMin': 2,
      },
      'units': {'temp': 'C', 'volume': 'L', 'lang': 'ru', 'timeFormat': '24h'},
      'updated_at': nowIso,
    });

    final rnd = Random(42);
    final historyRows = <Map<String, dynamic>>[];
    for (var i = 0; i < 168; i++) {
      final t = now.subtract(Duration(hours: 167 - i));
      final h = t.hour;
      double temp = 24 + 5 * sin((h - 9) * pi / 12) + rnd.nextDouble() * 1.2 - 0.6;
      double hum = 68 - (temp - 24) * 1.8 + rnd.nextDouble() * 4 - 2;
      double soil = 55 - (i % 48) * 0.35 + rnd.nextDouble() * 2 - 1;
      double light = (h >= 6 && h <= 20) ? 30000 * sin((h - 6) * pi / 14) : 0;

      if (i == 60) temp = 45.2;
      if (i == 61) temp = 38.4;
      if (i >= 110 && i <= 112) soil = 26.0 + (i - 110);
      if (i == 140) hum = 92;

      historyRows.add({
        'greenhouse_id': greenhouseId,
        'user_id': userId,
        'air_temp': double.parse(temp.toStringAsFixed(1)),
        'air_humidity': double.parse(hum.toStringAsFixed(1)),
        'soil_moisture': double.parse(soil.toStringAsFixed(1)),
        'light': light.round(),
        'recorded_at': t.toIso8601String(),
      });
    }
    await _client.from('readings_history').insert(historyRows);
  }

  String _translateAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid credentials')) {
      return 'Неверный email или пароль';
    }
    if (lower.contains('already registered') ||
        lower.contains('user already exists')) {
      return 'Пользователь с таким email уже зарегистрирован';
    }
    if (lower.contains('email not confirmed')) {
      return 'Подтвердите email перед входом';
    }
    if (lower.contains('password') && lower.contains('least')) {
      return 'Пароль должен содержать не менее 6 символов';
    }
    if (lower.contains('unable to validate email') ||
        lower.contains('invalid format')) {
      return 'Введите корректный email';
    }
    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('timeout') ||
        lower.contains('failed host lookup')) {
      return 'Ошибка сети';
    }
    return message;
  }

  bool _isNetworkError(Object error) {
    final s = error.toString().toLowerCase();
    return s.contains('socketexception') ||
        s.contains('failed host lookup') ||
        s.contains('network') ||
        s.contains('timeout');
  }
}
