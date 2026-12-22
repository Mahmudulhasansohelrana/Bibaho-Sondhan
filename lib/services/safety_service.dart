import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SafetyService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // বায়োডাটা রিপোর্ট
  Future<void> reportBiodata({
    required String targetUid,
    required String reason,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (user.uid == targetUid) {
      throw Exception('নিজের বায়োডাটা রিপোর্ট করা যাবে না।');
    }

    if (reason.trim().isEmpty) {
      throw Exception('রিপোর্টের কারণ লিখুন।');
    }

    await _db.collection('reports').add({
      'reporterUid': user.uid,
      'targetUid': targetUid,
      'reason': reason.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // সদস্য ব্লক
  Future<void> blockUser({
    required String targetUid,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (user.uid == targetUid) {
      throw Exception('নিজেকে ব্লক করা যাবে না।');
    }

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('blocked')
        .doc(targetUid)
        .set({
      'blockedUid': targetUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ব্লক তুলে দেওয়া
  Future<void> unblockUser({
    required String targetUid,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('blocked')
        .doc(targetUid)
        .delete();
  }

  // ব্লক করা সদস্যদের তালিকা
  Stream<QuerySnapshot<Map<String, dynamic>>> blockedUsers() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    return _db
        .collection('users')
        .doc(user.uid)
        .collection('blocked')
        .snapshots();
  }
}
