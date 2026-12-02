const paramKeys = ['airTemp', 'airHumidity', 'soilMoisture', 'light'];

const paramLabels = {
  'airTemp': 'Температура воздуха',
  'airHumidity': 'Влажность воздуха',
  'soilMoisture': 'Влажность почвы',
  'light': 'Освещённость',
};

const paramUnits = {
  'airTemp': '°C',
  'airHumidity': '%',
  'soilMoisture': '%',
  'light': 'лк',
};

class Range {
  final double min;
  final double max;
  const Range(this.min, this.max);

  factory Range.fromMap(Map<String, dynamic> m) =>
      Range((m['min'] as num).toDouble(), (m['max'] as num).toDouble());

  bool contains(double v) => v >= min && v <= max;
}

/// Допустимые диапазоны из settings/main.
class Thresholds {
  final Map<String, Range> ranges;
  Thresholds(this.ranges);

  factory Thresholds.fromSettings(Map<String, dynamic>? settings) {
    final raw = settings?['thresholds'];
    final result = <String, Range>{};
    if (raw is Map) {
      for (final k in paramKeys) {
        final v = raw[k];
        if (v is Map) result[k] = Range.fromMap(Map<String, dynamic>.from(v));
      }
    }
    return Thresholds(result);
  }

  bool isOutside(String param, num value) {
    final r = ranges[param];
    return r != null && !r.contains(value.toDouble());
  }
}
