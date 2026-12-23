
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

  Future<void> sendRequest({required String targetUid}) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
        final myProfile = await _db.collection('biodata').doc(user.uid).get();
    final myAge = myProfile.data()?['age'];
    if (myAge is! int || myAge < 18) {
      throw Exception('যোগাযোগের সুবিধা শুধু ১৮ বছর বা তার বেশি বয়সীদের জন্য।');
    }
    if (user.uid == targetUid) {
      throw Exception('নিজের বায়োডাটায় অনুরোধ পাঠানো যাবে না।');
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

    final targetDoc = await _db.collection('biodata').doc(targetUid).get();
    if (!targetDoc.exists || targetDoc.data()?['status'] != 'approved') {
      throw Exception('অনুমোদিত বায়োডাটা পাওয়া যায়নি।');
    }

    final targetData = targetDoc.data()!;
        final targetAge = targetData['age'];
    if (targetAge is! int || targetAge < 18) {
      throw Exception('১৮ বছরের কম বয়সী সদস্যের সঙ্গে যোগাযোগের অনুরোধ করা যাবে না।');
    }
    final profession = (targetData['profession'] ?? '').toString();
    final fee = await _feeService.getFee(_feeCategory(profession));

    final requestId = '${targetUid}_${user.uid}';
    final requestRef = _db.collection('contact_requests').doc(requestId);

    if ((await requestRef.get()).exists) {
      throw Exception('এই বায়োডাটায় আগে থেকেই অনুরোধ পাঠানো হয়েছে।');
    }

    await requestRef.set({
      'requesterUid': user.uid,
      'targetUid': targetUid,
      'targetName': targetData['name'] ?? '',
      'profession': profession,
      'fee': fee,
      'paymentStatus': 'pending',
      'recipientConsent': false,
      'status': 'awaiting_payment',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
