import 'package:cloud_firestore/cloud_firestore.dart';

/// Plant Wiki: crops и articles.
class WikiRepo {
  final _db = FirebaseFirestore.instance;

  Stream<List<Map<String, dynamic>>> watchCrops() => _db.collection('crops').snapshots().map(
        (s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      );

  Stream<Map<String, dynamic>?> watchCrop(String id) =>
      _db.collection('crops').doc(id).snapshots().map((d) => d.data());

  Stream<List<Map<String, dynamic>>> watchArticles(String category) => _db
      .collection('articles')
      .where('category', isEqualTo: category)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());
}
