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

  Future<void> sendRequest({
    required String targetUid,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (user.uid == targetUid) {
      throw Exception('নিজের বায়োডাটায় অনুরোধ পাঠানো যাবে না।');
    }

    final myProfile =
        await _db.collection('biodata').doc(user.uid).get();

    if (!myProfile.exists) {
      throw Exception('আপনার বায়োডাটা পাওয়া যায়নি।');
    }

    final myData = myProfile.data()!;
    final myAge = myData['age'];

    if (myAge is! int || myAge < 18) {
      throw Exception('যোগাযোগের সুবিধা শুধু ১৮ বছর বা তার বেশি বয়সীদের জন্য।');
    }

    final myBlock = await _db
        .collection('users')
        .doc(user.uid)
        .collection('blocked')
        .doc(targetUid)
        .get();

    if (myBlock.exists) {
      throw Exception('এই সদস্যের সঙ্গে যোগাযোগের অনুরোধ পাঠানো যাচ্ছে না।');
    }

    final targetDoc =
        await _db.collection('biodata').doc(targetUid).get();

    if (!targetDoc.exists ||
        targetDoc.data()?['status'] != 'approved') {
      throw Exception('অনুমোদিত বায়োডাটা পাওয়া যায়নি।');
    }

    final targetData = targetDoc.data()!;
    final targetAge = targetData['age'];

    if (targetAge is! int || targetAge < 18) {
      throw Exception('১৮ বছরের কম বয়সী সদস্যের সঙ্গে যোগাযোগ করা যাবে না।');
    }

    final requesterProfession =
        (myData['profession'] ?? '').toString();

    final targetProfession =
        (targetData['profession'] ?? '').toString();

    if (requesterProfession.trim().isEmpty) {
      throw Exception('আপনার বায়োডাটায় পেশা উল্লেখ করুন।');
    }

    final requesterCategory = _feeCategory(requesterProfession);

    // আবেদনকারীর নিজের পেশা অনুযায়ী যোগাযোগের হাদীয়া।
    final contactFee =
        await _feeService.getFee(requesterCategory);

    // প্রাপকের নিজের পেশা অনুযায়ী সম্মতির হাদীয়া।
    final recipientCategory = _feeCategory(targetProfession);
    final consentFee =
        await _feeService.getConsentFee(recipientCategory);

    // প্রতিটি আবেদনের জন্য আলাদা ID।
    final requestRef =
        _db.collection('contact_requests').doc();

    await requestRef.set({
      'requesterUid': user.uid,
      'targetUid': targetUid,
      'targetName': targetData['name'] ?? '',

      'requesterProfession': requesterProfession,
      'requesterCategory': requesterCategory,
      'targetProfession': targetProfession,
      'recipientCategory': recipientCategory,

      'fee': contactFee,
      'contactFee': contactFee,
      'consentFee': consentFee,

      'paymentStatus':
          contactFee == 0 ? 'verified' : 'pending',
      'paymentMethod': contactFee == 0 ? 'free' : null,
      'paymentTrxId': null,

      'consentPaymentStatus':
          consentFee == 0 ? 'verified' : 'pending',
      'consentPaymentMethod':
          consentFee == 0 ? 'free' : null,
      'consentPaymentTrxId': null,

      'recipientConsent': false,
      'status': contactFee == 0
          ? 'awaiting_recipient'
          : 'awaiting_payment',

      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
