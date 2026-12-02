import 'package:cloud_firestore/cloud_firestore.dart';

/// Настройки пользователя: settings/main.
class SettingsRepo {
  final _doc = FirebaseFirestore.instance.collection('settings').doc('main');

  Stream<Map<String, dynamic>?> watch() => _doc.snapshots().map((d) => d.data());

  /// «Применить пороги для культуры».
  Future<void> applyCrop(String cropId, String stage, Map<String, dynamic> thresholds) =>
      _doc.set(
        {
          'cropId': cropId,
          'stage': stage,
          'thresholds': thresholds,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
}
