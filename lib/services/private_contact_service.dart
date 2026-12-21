
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PrivateContactService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // নিজের ব্যক্তিগত ফোন নম্বর সংরক্ষণ
  Future<void> saveMyPhone({
    required String phone,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    String normalized = phone.replaceAll(
      RegExp(r'[\s-]'),
      '',
    );

    if (normalized.startsWith('+88')) {
      normalized = normalized.substring(3);
    } else if (normalized.startsWith('88') &&
        normalized.length == 13) {
      normalized = normalized.substring(2);
    }

    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(normalized)) {
      throw Exception('সঠিক ১১ সংখ্যার বাংলাদেশি মোবাইল নম্বর দিন।');
    }

    await _db.collection('private_biodata').doc(user.uid).set({
      'userId': user.uid,
      'phone': normalized,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // সম্মতি পাওয়া গেলে অন্য সদস্যের ফোন নম্বর দেখা
  Future<String?> getConsentedPhone({
    required String targetUid,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (user.uid == targetUid) {
      throw Exception('নিজের নম্বর দেখার জন্য প্রোফাইল ব্যবহার করুন।');
    }

    final requestId = '${targetUid}_${user.uid}';

    final request = await _db
        .collection('contact_requests')
        .doc(requestId)
        .get();

    final data = request.data();

    if (!request.exists ||
        data?['paymentStatus'] != 'verified' ||
        data?['recipientConsent'] != true) {
      throw Exception('পেমেন্ট যাচাই ও প্রাপকের সম্মতি প্রয়োজন।');
    }

    final privateDoc = await _db
        .collection('private_biodata')
        .doc(targetUid)
        .get();

    if (!privateDoc.exists) {
      throw Exception('সদস্যের ফোন নম্বর সংরক্ষিত নেই।');
    }

    return privateDoc.data()?['phone'] as String?;
  }
}
