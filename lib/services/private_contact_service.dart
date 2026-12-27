
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PrivateContactService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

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

  // উভয় পক্ষের পেমেন্ট যাচাই এবং প্রাপকের সম্মতি ছাড়া
  // ব্যক্তিগত ফোন নম্বর দেখানো যাবে না।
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

    final requests = await _db
        .collection('contact_requests')
        .where('requesterUid', isEqualTo: user.uid)
        .get();

    bool eligibleRequestFound = false;

    for (final doc in requests.docs) {
      final data = doc.data();

      if (data['targetUid'] != targetUid) continue;

      if (data['status'] == 'cancelled' ||
          data['status'] == 'rejected' ||
          data['recipientRejected'] == true) {
        continue;
      }

      final contactFee = data['contactFee'] is num
          ? (data['contactFee'] as num).toInt()
          : (data['fee'] is num
              ? (data['fee'] as num).toInt()
              : 0);

      final consentFee = data['consentFee'] is num
          ? (data['consentFee'] as num).toInt()
          : 0;

      final contactPaymentVerified =
          data['paymentStatus'] == 'verified';

      final consentPaymentVerified =
          consentFee == 0 ||
          data['consentPaymentStatus'] == 'verified';

      final recipientConsented =
          data['recipientConsent'] == true;

      final contactPaymentValid =
          contactFee == 0 || contactPaymentVerified;

      if (contactPaymentValid &&
          consentPaymentVerified &&
          recipientConsented) {
        eligibleRequestFound = true;
        break;
      }
    }

    if (!eligibleRequestFound) {
      throw Exception(
        'উভয় পক্ষের হাদীয়া যাচাই এবং প্রাপকের সম্মতি সম্পন্ন হয়নি।',
      );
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
