import 'package:cloud_firestore/cloud_firestore.dart';

class ContactFeeService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Map<String, int> defaultFees = {
    'চাকরিজীবী': 300,
    'ব্যবসায়ী': 200,
    'শিক্ষার্থী': 100,
    'বেকার': 100,
  };

  static const Map<String, int> defaultConsentFees = {
    'চাকরিজীবী': 0,
    'ব্যবসায়ী': 0,
    'শিক্ষার্থী': 0,
    'বেকার': 0,
  };

  static const List<String> categories = [
    'চাকরিজীবী',
    'ব্যবসায়ী',
    'শিক্ষার্থী',
    'বেকার',
  ];

  Future<Map<String, dynamic>> _readSettings() async {
    final doc = await _db
        .collection('settings')
        .doc('contact_fees')
        .get();

    return doc.data() ?? {};
  }

  Map<String, int> _readFeeMap(
    dynamic source,
    Map<String, int> fallback,
  ) {
    final result = <String, int>{};

    for (final category in categories) {
      final value = source is Map ? source[category] : null;

      result[category] = value is num
          ? value.toInt()
          : fallback[category] ?? 0;
    }

    return result;
  }

  Future<Map<String, int>> getContactFees() async {
    final data = await _readSettings();

    // পুরোনো fees ফিল্ডের মানও সংরক্ষিত থাকবে।
    return _readFeeMap(
      data['contactFees'] ?? data['fees'],
      defaultFees,
    );
  }

  Future<Map<String, int>> getConsentFees() async {
    final data = await _readSettings();

    return _readFeeMap(
      data['consentFees'],
      defaultConsentFees,
    );
  }

  /// সরাসরি যোগাযোগের হাদীয়া আবেদনকারীর নিজের পেশা অনুযায়ী।
  Future<Map<String, int>> getDirectContactFees() async {
    final data = await _readSettings();
    return _readFeeMap(data['directContactFees'], const {
      'চাকরিজীবী': 0,
      'ব্যবসায়ী': 0,
      'শিক্ষার্থী': 0,
      'বেকার': 0,
    });
  }

  Future<int> getDirectContactFee([String profession = '']) async {
    final fees = await getDirectContactFees();
    if (profession.isNotEmpty) return fees[profession] ?? 0;
    final data = await _readSettings();
    final legacy = data['directContactFee'];
    return legacy is num && legacy >= 0 ? legacy.toInt() : 0;
  }

  Future<int> getFee(String profession) async {
    final fees = await getContactFees();
    return fees[profession] ?? 0;
  }

  Future<int> getConsentFee(String profession) async {
    final fees = await getConsentFees();
    return fees[profession] ?? 0;
  }

  Future<Map<String, int>> getAllFees() {
    return getContactFees();
  }

  Future<void> updateFees(Map<String, int> fees) async {
    _validateFees(fees);

    await _db.collection('settings').doc('contact_fees').set({
      'fees': fees,
      'contactFees': fees,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateBothFees({
    required Map<String, int> contactFees,
    required Map<String, int> consentFees,
    required int directContactFee,
    Map<String, int>? directContactFees,
  }) async {
    _validateFees(contactFees);
    _validateFees(consentFees);
    if (directContactFee < 0) {
      throw ArgumentError('সরাসরি যোগাযোগের হাদীয়া শূন্য বা তার বেশি হতে হবে.');
    }
    if (directContactFees != null) _validateFees(directContactFees);

    await _db.collection('settings').doc('contact_fees').set({
      'fees': contactFees,
      'contactFees': contactFees,
      'consentFees': consentFees,
      if (directContactFees != null) 'directContactFees': directContactFees,
      'directContactFee': directContactFees == null
          ? directContactFee
          : FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  void _validateFees(Map<String, int> fees) {
    if (fees.length != categories.length ||
        !categories.every(fees.containsKey)) {
      throw ArgumentError('চারটি ক্যাটাগরির হাদীয়া দিতে হবে।');
    }

    for (final category in categories) {
      if (fees[category] == null || fees[category]! < 0) {
        throw ArgumentError('হাদীয়া শূন্য বা তার বেশি হতে হবে।');
      }
    }
  }
}
