import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ContactRequestService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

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
final myBlock = await _db
    .collection('users')
    .doc(user.uid)
    .collection('blocked')
    .doc(targetUid)
    .get();

final theirBlock = await _db
    .collection('users')
    .doc(targetUid)
    .collection('blocked')
    .doc(user.uid)
    .get();

if (myBlock.exists || theirBlock.exists) {
  throw Exception('এই সদস্যের সঙ্গে যোগাযোগের অনুরোধ পাঠানো যাচ্ছে না।');
}
    final targetDoc =
        await _db.collection('biodata').doc(targetUid).get();

    if (!targetDoc.exists ||
        targetDoc.data()?['status'] != 'approved') {
      throw Exception('অনুমোদিত বায়োডাটা পাওয়া যায়নি।');
    }

    final targetData = targetDoc.data()!;
    final profession =
        (targetData['profession'] ?? '').toString().toLowerCase();

    int fee = 100;

    if (profession.contains('চাকরি')) {
      fee = 300;
    } else if (profession.contains('ব্যবসা')) {
      fee = 200;
    } else if (profession.contains('শিক্ষার্থী')) {
      fee = 100;
    } else if (profession.contains('বেকার')) {
      fee = 100;
    }

    final requestId = '${targetUid}_${user.uid}';
    final requestRef =
        _db.collection('contact_requests').doc(requestId);

    if ((await requestRef.get()).exists) {
      throw Exception('এই বায়োডাটায় আগে থেকেই অনুরোধ পাঠানো হয়েছে।');
    }

    await requestRef.set({
      'requesterUid': user.uid,
      'targetUid': targetUid,
      'targetName': targetData['name'] ?? '',
      'profession': targetData['profession'] ?? '',
      'fee': fee,
      'paymentStatus': 'pending',
      'recipientConsent': false,
      'status': 'awaiting_payment',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
