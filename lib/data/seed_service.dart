import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Заполняет базу тестовыми данными (кнопка в «Настройках»).
/// Идемпотентно: повторный запуск перезаписывает те же документы,
/// а история сдвигается к текущему времени.
class SeedService {
  final _db = FirebaseFirestore.instance;

  Future<void> run() async {
    final now = DateTime.now();
    final batch = _db.batch();

    // readings/current
    batch.set(_db.collection('readings').doc('current'), {
      'airTemp': 24.6,
      'airHumidity': 68,
      'soilMoisture': 41,
      'light': 12400,
      'updatedAt': Timestamp.fromDate(now),
    });

    // devices
    const devices = {'irrigation': true, 'ventilation': false, 'light': false};
    devices.forEach((id, on) {
      batch.set(_db.collection('devices').doc(id), {
        'state': on,
        'mode': 'manual',
        'updatedAt': Timestamp.fromDate(now),
      });
    });

    // settings/main
    batch.set(_db.collection('settings').doc('main'), {
      'cropId': 'tomato',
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
    });

    // history: 7 дней x 24 часа = 168 записей, с выбросами
    final rnd = Random(42);
    for (var i = 0; i < 168; i++) {
      final t = now.subtract(Duration(hours: 167 - i));
      final h = t.hour;
      double temp = 24 + 5 * sin((h - 9) * pi / 12) + rnd.nextDouble() * 1.2 - 0.6;
      double hum = 68 - (temp - 24) * 1.8 + rnd.nextDouble() * 4 - 2;
      double soil = 55 - (i % 48) * 0.35 + rnd.nextDouble() * 2 - 1;
      double light = (h >= 6 && h <= 20) ? 30000 * sin((h - 6) * pi / 14) : 0;

      // значения вне нормы (для проверки алертов на неделе 5)
      if (i == 60) temp = 45.2;
      if (i == 61) temp = 38.4;
      if (i >= 110 && i <= 112) soil = 26.0 + (i - 110);
      if (i == 140) hum = 92;

      batch.set(_db.collection('history').doc('h_${t.millisecondsSinceEpoch}'), {
        'timestamp': Timestamp.fromDate(t),
        'airTemp': double.parse(temp.toStringAsFixed(1)),
        'airHumidity': double.parse(hum.toStringAsFixed(1)),
        'soilMoisture': double.parse(soil.toStringAsFixed(1)),
        'light': light.round(),
      });
    }

    // crops
    batch.set(_db.collection('crops').doc('tomato'), {
      'name': 'Помидоры',
      'description': 'Легко выращивать',
      'stages': {
        'seedling': _stage('Рассада', [18, 26], [60, 80], [50, 75], [8000, 30000],
            ['Не заливайте: почва влажная, но не мокрая.', 'Нужно много света, иначе рассада вытянется.']),
        'flowering': _stage('Цветение', [12, 35], [50, 85], [30, 70], [5000, 40000],
            ['Поливайте у корня, а не на листья.', 'В жару выше 30 °C открывайте окно.']),
        'fruiting': _stage('Плодоношение', [15, 30], [50, 80], [40, 70], [10000, 40000],
            ['Поливайте регулярно: от перепадов влаги плоды трескаются.', 'Убирайте нижние листья для проветривания.']),
      },
      'source': 'TODO: добавить реальный источник',
    });
    batch.set(_db.collection('crops').doc('cucumber'), {
      'name': 'Огурцы',
      'description': 'Нужен частый полив',
      'stages': {
        'seedling': _stage('Рассада', [22, 28], [65, 85], [60, 80], [8000, 30000],
            ['Огурцы не любят холодную воду.']),
        'flowering': _stage('Цветение', [20, 30], [60, 85], [60, 80], [8000, 35000],
            ['Поливайте тёплой водой утром.']),
        'fruiting': _stage('Плодоношение', [20, 30], [60, 85], [65, 80], [8000, 35000],
            ['Собирайте плоды часто, чтобы росли новые.']),
      },
      'source': 'TODO: добавить реальный источник',
    });

    // articles
    final articles = [
      {
        'category': 'soil',
        'title': 'Как улучшить почву',
        'howToRecognize': 'Почва плотная, после полива долго держит воду или быстро сохнет и трескается.',
        'whatToDo': 'Добавьте компост или перегной и рыхлите верхний слой.',
        'source': 'TODO',
      },
      {
        'category': 'pests',
        'title': 'Тля на рассаде',
        'howToRecognize': 'Мелкие насекомые на молодых листьях и липкий налёт.',
        'whatToDo': 'Смойте водой, обработайте мыльным раствором, осмотрите соседние растения.',
        'source': 'TODO',
      },
      {
        'category': 'weeds',
        'title': 'Как убрать сорняки',
        'howToRecognize': 'Быстрорастущая трава между грядками, не похожая на посаженную культуру.',
        'whatToDo': 'Пропалывайте до появления семян, мульчируйте почву.',
        'source': 'TODO',
      },
      {
        'category': 'plants',
        'title': 'Как выбрать сорт',
        'howToRecognize': 'Сорта отличаются по высоте, срокам и устойчивости к жаре.',
        'whatToDo': 'Для закрытой теплицы выбирайте сорта, подходящие для теплиц.',
        'source': 'TODO',
      },
    ];
    for (var i = 0; i < articles.length; i++) {
      batch.set(_db.collection('articles').doc('a$i'), articles[i]);
    }

    await batch.commit(); // 1 + 3 + 1 + 168 + 2 + 4 = 179 операций (< 500)
  }

  Map<String, dynamic> _stage(String label, List<num> t, List<num> h, List<num> s,
      List<num> l, List<String> tips) {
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
}
