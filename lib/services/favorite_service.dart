import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoriteService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _favorites =>
      _db.collection('favorites').doc(_uid).collection('items');

  Future<void> addFavorite({
    required String biodataId,
  }) async {
    await _favorites.doc(biodataId).set({
      'biodataId': biodataId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFavorite(String biodataId) async {
    await _favorites.doc(biodataId).delete();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getFavorites() {
    return _favorites.orderBy('createdAt', descending: true).snapshots();
  }

  Future<bool> isFavorite(String biodataId) async {
    final doc = await _favorites.doc(biodataId).get();
    return doc.exists;
  }
}
