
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

    if (fees is Map) {
      final value = fees[profession];
      if (value is num) {
        return value.toInt();
      }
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

    final result = <String, int>{};

    for (final profession in defaultFees.keys) {
      final value = fees is Map ? fees[profession] : null;

      if (value is num) {
        result[profession] = value.toInt();
      } else {
        result[profession] = defaultFees[profession]!;
      }
    }

    return result;
  }

  Future<void> updateFees(Map<String, int> fees) async {
    const requiredCategories = [
      'চাকরিজীবী',
      'ব্যবসায়ী',
      'শিক্ষার্থী',
      'বেকার',
    ];

    if (fees.length != requiredCategories.length ||
        !requiredCategories.every(fees.containsKey)) {
      throw ArgumentError('চারটি ক্যাটাগরির ফি দিতে হবে।');
    }

    for (final category in requiredCategories) {
      final value = fees[category]!;

      if (value < 0 || value > 5000) {
        throw ArgumentError('ফি ০ থেকে ৫০০০ টাকার মধ্যে হতে হবে।');
      }
    }

    await _db.collection('settings').doc('contact_fees').set({
      'fees': fees,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
