import 'package:supabase_flutter/supabase_flutter.dart';

/// Plant Wiki: чтение культур (`crops`) и статей (`articles`) из Supabase
/// с резервным локальным списком, если таблицы пусты или ещё не созданы.
class WikiRepo {
  SupabaseClient get _client => Supabase.instance.client;

  Stream<List<Map<String, dynamic>>> watchCrops() =>
      Stream.fromFuture(_fetchCrops()).asBroadcastStream();

  Stream<Map<String, dynamic>?> watchCrop(String id) =>
      Stream.fromFuture(_fetchCrop(id)).asBroadcastStream();

  Stream<List<Map<String, dynamic>>> watchArticles(String category) =>
      Stream.fromFuture(_fetchArticles(category)).asBroadcastStream();

  Future<List<Map<String, dynamic>>> _fetchCrops() async {
    try {
      final rows = await _client.from('crops').select();
      if (rows.isNotEmpty) {
        return rows.map((r) => Map<String, dynamic>.from(r)).toList();
      }
    } catch (_) {
      // Используем локальный справочник, если таблица ещё не создана в Supabase.
    }
    return _fallbackCrops;
  }

  Future<Map<String, dynamic>?> _fetchCrop(String id) async {
    try {
      final row =
          await _client.from('crops').select().eq('id', id).maybeSingle();
      if (row != null) return Map<String, dynamic>.from(row);
    } catch (_) {
      // Fallback ниже.
    }
    for (final c in _fallbackCrops) {
      if (c['id'] == id) return c;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> _fetchArticles(String category) async {
    try {
      final rows = await _client
          .from('articles')
          .select()
          .eq('category', category);
      if (rows.isNotEmpty) {
        return rows.map((r) => Map<String, dynamic>.from(r)).toList();
      }
    } catch (_) {
      // Fallback ниже.
    }
    return _fallbackArticles
        .where((a) => a['category'] == category)
        .toList();
  }

  static Map<String, dynamic> _stage(
    String label,
    List<num> t,
    List<num> h,
    List<num> s,
    List<num> l,
    List<String> tips,
  ) {
    Map<String, dynamic> r(List<num> v) => {'min': v[0], 'max': v[1]};
    return {
      'label': label,
      'thresholds': {
        'airTemp': r(t),
        'airHumidity': r(h),
        'soilMoisture': r(s),
        'light': r(l),
      },
      'tips': tips,
    };
  }

  static final List<Map<String, dynamic>> _fallbackCrops = [
    {
      'id': 'tomato',
      'name': 'Помидоры',
      'description': 'Легко выращивать',
      'stages': {
        'seedling': _stage(
          'Рассада',
          [18, 26],
          [60, 80],
          [50, 75],
          [8000, 30000],
          [
            'Не заливайте: почва влажная, но не мокрая.',
            'Нужно много света, иначе рассада вытянется.',
          ],
        ),
        'flowering': _stage(
          'Цветение',
          [12, 35],
          [50, 85],
          [30, 70],
          [5000, 40000],
          [
            'Поливайте у корня, а не на листья.',
            'В жару выше 30 °C открывайте окно.',
          ],
        ),
        'fruiting': _stage(
          'Плодоношение',
          [15, 30],
          [50, 80],
          [40, 70],
          [10000, 40000],
          [
            'Поливайте регулярно: от перепадов влаги плоды трескаются.',
            'Убирайте нижние листья для проветривания.',
          ],
        ),
      },
      'source': 'Справочник агронома: томаты в защищённом грунте',
    },
    {
      'id': 'cucumber',
      'name': 'Огурцы',
      'description': 'Нужен частый полив',
      'stages': {
        'seedling': _stage(
          'Рассада',
          [22, 28],
          [65, 85],
          [60, 80],
          [8000, 30000],
          ['Огурцы не любят холодную воду.'],
        ),
        'flowering': _stage(
          'Цветение',
          [20, 30],
          [60, 85],
          [60, 80],
          [8000, 35000],
          ['Поливайте тёплой водой утром.'],
        ),
        'fruiting': _stage(
          'Плодоношение',
          [20, 30],
          [60, 85],
          [65, 80],
          [8000, 35000],
          ['Собирайте плоды часто, чтобы росли новые.'],
        ),
      },
      'source': 'Справочник агронома: огурцы в теплице',
    },
  ];

  static const List<Map<String, dynamic>> _fallbackArticles = [
    {
      'category': 'soil',
      'title': 'Как улучшить почву',
      'howToRecognize':
          'Почва плотная, после полива долго держит воду или быстро сохнет и трескается.',
      'whatToDo': 'Добавьте компост или перегной и рыхлите верхний слой.',
      'source': 'Справочник агронома',
    },
    {
      'category': 'pests',
      'title': 'Тля на рассаде',
      'howToRecognize':
          'Мелкие насекомые на молодых листьях и липкий налёт.',
      'whatToDo':
          'Смойте водой, обработайте мыльным раствором, осмотрите соседние растения.',
      'source': 'Справочник по защите растений',
    },
    {
      'category': 'weeds',
      'title': 'Как убрать сорняки',
      'howToRecognize':
          'Быстрорастущая трава между грядками, не похожая на посаженную культуру.',
      'whatToDo': 'Пропалывайте до появления семян, мульчируйте почву.',
      'source': 'Справочник агронома',
    },
    {
      'category': 'plants',
      'title': 'Как выбрать сорт',
      'howToRecognize':
          'Сорта отличаются по высоте, срокам и устойчивости к жаре.',
      'whatToDo':
          'Для закрытой теплицы выбирайте сорта, подходящие для теплиц.',
      'source': 'Практическое руководство по тепличным культурам',
    },
  ];
}
