import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'contact_fee_service.dart';

class ContactRequestService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ContactFeeService _feeService = ContactFeeService();

  String _feeCategory(String profession) {
    final value = profession.toLowerCase();
    if (value.contains('চাকরি')) return 'চাকরিজীবী';
    if (value.contains('ব্যবসা')) return 'ব্যবসায়ী';
    if (value.contains('শিক্ষার্থী')) return 'শিক্ষার্থী';
    return 'বেকার';
  }

  Future<String> sendRequest({required String targetUid}) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    if (user.uid == targetUid) {
      throw Exception('নিজের বায়োডাটায় অনুরোধ পাঠানো যাবে না।');
    }

    final myProfile = await _db.collection('biodata').doc(user.uid).get();
    if (!myProfile.exists) throw Exception('আপনার বায়োডাটা পাওয়া যায়নি।');
    final myData = myProfile.data()!;
    final myAge = myData['age'];
    if (myAge is! int || myAge < 18) {
      throw Exception('যোগাযোগের সুবিধা শুধু ১৮ বছর বা তার বেশি বয়সীদের জন্য।');
    }

    final myBlock = await _db.collection('users').doc(user.uid)
        .collection('blocked').doc(targetUid).get();
    if (myBlock.exists) {
      throw Exception('এই সদস্যের সঙ্গে যোগাযোগের অনুরোধ পাঠানো যাচ্ছে না।');
    }

    final targetDoc = await _db.collection('biodata').doc(targetUid).get();
    if (!targetDoc.exists || targetDoc.data()?['status'] != 'approved') {
      throw Exception('অনুমোদিত বায়োডাটা পাওয়া যায়নি।');
    }

    final targetData = targetDoc.data()!;
    final targetAge = targetData['age'];
    if (targetAge is! int || targetAge < 18) {
      throw Exception('১৮ বছরের কম বয়সী সদস্যের সঙ্গে যোগাযোগ করা যাবে না।');
    }

    final targetProfession = (targetData['profession'] ?? '').toString().trim();
    if (targetProfession.isEmpty) {
      throw Exception('প্রাপকের বায়োডাটায় পেশা উল্লেখ নেই।');
    }

    // মধ্যস্থতাকারীর মাধ্যমে যোগাযোগের হাদীয়া প্রাপকের পেশা অনুযায়ী;
    // আবেদনকারী/প্রেরক একাই এই হাদীয়া পরিশোধ করবেন।
    final recipientCategory = _feeCategory(targetProfession);
    final contactFee = await _feeService.getFee(recipientCategory);

    // Rules-এর সঙ্গে একই deterministic document ID ব্যবহার করতে হবে।
    final requestId = '${targetUid}_${user.uid}';
    final requestRef = _db.collection('contact_requests').doc(requestId);
    final existing = await requestRef.get();
    if (existing.exists) {
      final status = existing.data()?['status']?.toString() ?? '';
      if (status != 'cancelled' && status != 'rejected') {
        throw Exception('এই সদস্যের কাছে আপনার একটি চলমান যোগাযোগের আবেদন আছে।');
      }
    }

    await requestRef.set({
      'requesterUid': user.uid,
      'targetUid': targetUid,
      'targetName': targetData['name'] ?? '',
      'profession': targetProfession,
      'fee': contactFee,
      'paymentStatus': contactFee == 0 ? 'verified' : 'pending',
      'paymentMethod': contactFee == 0 ? 'free' : null,
      'paymentTrxId': null,
      'recipientConsent': false,
      'status': contactFee == 0 ? 'awaiting_recipient' : 'awaiting_payment',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return requestId;
  }

  Future<void> submitPayment({
    required String requestId,
    required String method,
    required String trxId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    final cleanTrx = trxId.trim().toUpperCase();
    final normalizedMethod = method == 'bKash' ? 'বিকাশ'
        : method == 'Nagad' ? 'নগদ' : method;
    final expectedLength = normalizedMethod == 'বিকাশ' ? 10
        : normalizedMethod == 'নগদ' ? 8 : 0;
    if (expectedLength == 0 ||
        cleanTrx.length != expectedLength ||
        !RegExp(r'^[A-Z0-9]+

    await ref.update({
      'paymentStatus': 'payment_submitted',
      'paymentMethod': normalizedMethod,
      'paymentTrxId': cleanTrx,
      'paymentSubmittedAt': FieldValue.serverTimestamp(),
      'status': 'payment_submitted',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
).hasMatch(cleanTrx)) {
      throw Exception(expectedLength == 10
          ? 'সঠিক ১০ অক্ষরের বিকাশ TrxID দিন।'
          : expectedLength == 8
              ? 'সঠিক ৮ অক্ষরের নগদ TrxID দিন।'
              : 'সঠিক পেমেন্ট মাধ্যম নির্বাচন করুন।');
    }

    final ref = _db.collection('contact_requests').doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('যোগাযোগের আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['requesterUid'] != user.uid) {
      throw Exception('শুধু আবেদনকারী নিজের পেমেন্ট জমা দিতে পারবেন।');
    }
    if (data['status'] == 'cancelled' || data['status'] == 'rejected') {
      throw Exception('এই আবেদনটির পেমেন্ট জমা দেওয়া যাবে না।');
    }
    if (data['paymentStatus'] == 'verified' ||
        (data['paymentTrxId'] ?? '').toString().isNotEmpty) {
      throw Exception('এই পেমেন্টের তথ্য ইতোমধ্যে জমা হয়েছে।');
    }
    final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
    if (fee <= 0) throw Exception('এই আবেদনে পেমেন্ট প্রয়োজন নেই।');

    await ref.update({
      'paymentStatus': 'payment_submitted',
      'paymentMethod': method,
      'paymentTrxId': cleanTrx,
      'paymentSubmittedAt': FieldValue.serverTimestamp(),
      'status': 'payment_submitted',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
