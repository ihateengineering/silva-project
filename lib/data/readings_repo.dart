import 'package:cloud_firestore/cloud_firestore.dart';

/// Текущие показания (readings/current) и история (history).
class ReadingsRepo {
  final _db = FirebaseFirestore.instance;

  Stream<Map<String, dynamic>?> watchCurrent() =>
      _db.collection('readings').doc('current').snapshots().map((d) => d.data());

  /// История за последние [hours] часов, новые сверху.
  Stream<List<Map<String, dynamic>>> watchHistory({int hours = 168}) {
    final from = Timestamp.fromDate(DateTime.now().subtract(Duration(hours: hours)));
    return _db
        .collection('history')
        .where('timestamp', isGreaterThan: from)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }
}
