import 'package:cloud_firestore/cloud_firestore.dart';

const deviceIds = ['irrigation', 'ventilation', 'light'];

/// Устройства теплицы: devices/{irrigation|ventilation|light}.
class DevicesRepo {
  final _db = FirebaseFirestore.instance;

  Stream<Map<String, Map<String, dynamic>>> watchAll() =>
      _db.collection('devices').snapshots().map(
            (s) => {for (final d in s.docs) d.id: d.data()},
          );

  Future<void> setState(String id, bool on) => _db.collection('devices').doc(id).set(
        {'state': on, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );

  Future<void> setModeForAll(String mode) {
    final batch = _db.batch();
    for (final id in deviceIds) {
      batch.set(
        _db.collection('devices').doc(id),
        {'mode': mode, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    }
    return batch.commit();
  }
}
