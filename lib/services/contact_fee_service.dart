import 'package:cloud_firestore/cloud_firestore.dart';

class ContactFeeService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Map<String, int> defaultFees = {
    'চাকরিজীবী': 300,
    'ব্যবসায়ী': 200,
    'শিক্ষার্থী': 100,
    'বেকার': 100,
  };

  Future<int> getFee(String profession) async {
    final doc = await _db
        .collection('settings')
        .doc('contact_fees')
        .get();

    final data = doc.data();
    final fees = data?['fees'];

    if (fees is Map && fees[profession] != null) {
      return (fees[profession] as num).toInt();
    }

    return defaultFees[profession] ?? 100;
  }

  Future<Map<String, int>> getAllFees() async {
    final doc = await _db
        .collection('settings')
        .doc('contact_fees')
        .get();

    final data = doc.data();
    final fees = data?['fees'];

    if (fees is Map) {
      return fees.map(
        (key, value) => MapEntry(key.toString(), (value as num).toInt()),
      );
    }

    return Map<String, int>.from(defaultFees);
  }

  Future<void> updateFees(Map<String, int> fees) async {
    for (final entry in fees.entries) {
      if (entry.value < 0) {
        throw ArgumentError('ফি ঋণাত্মক হতে পারবে না।');
      }
    }

    await _db.collection('settings').doc('contact_fees').set({
      'fees': fees,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
