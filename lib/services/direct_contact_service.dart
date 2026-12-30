import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// সরাসরি যোগাযোগের আবেদন, একক আবেদনকারীর পেমেন্ট ও চ্যাট সক্রিয়করণ।
class DirectContactService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('direct_contact_requests');

  String _category(String profession) {
    final value = profession.toLowerCase();
    if (value.contains('চাকরি')) return 'চাকরিজীবী';
    if (value.contains('ব্যবসা')) return 'ব্যবসায়ী';
    if (value.contains('শিক্ষার্থী')) return 'শিক্ষার্থী';
    return 'বেকার';
  }

  Future<String> createRequest({required String targetUid}) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    if (user.uid == targetUid) throw Exception('নিজের বায়োডাটায় আবেদন করা যাবে না।');

    final requesterDoc = await _db.collection('biodata').doc(user.uid).get();
    final targetDoc = await _db.collection('biodata').doc(targetUid).get();
    if (!requesterDoc.exists) throw Exception('আপনার বায়োডাটা পাওয়া যায়নি।');
    if (!targetDoc.exists || targetDoc.data()?['status'] != 'approved') {
      throw Exception('অনুমোদিত বায়োডাটা পাওয়া যায়নি।');
    }

    final requester = requesterDoc.data()!;
    final target = targetDoc.data()!;
    final requesterAge = requester['age'];
    final targetAge = target['age'];
    if (requesterAge is! int || requesterAge < 18 ||
        targetAge is! int || targetAge < 18) {
      throw Exception('যোগাযোগের সুবিধা শুধু ১৮ বছর বা তার বেশি বয়সীদের জন্য।');
    }

    final requesterProfession = (requester['profession'] ?? '').toString().trim();
    final targetProfession = (target['profession'] ?? '').toString().trim();
    if (requesterProfession.isEmpty) throw Exception('আপনার বায়োডাটায় পেশা উল্লেখ করুন।');
    if (targetProfession.isEmpty) throw Exception('প্রাপকের বায়োডাটায় পেশা উল্লেখ নেই।');

    // ব্লক-নিয়ম Firestore Security Rules-এর notBlocked() দিয়ে
    // উভয় দিক থেকে যাচাই হয়। অন্য সদস্যের private blocked তালিকা
    // ক্লায়েন্ট থেকে পড়ার চেষ্টা করলে permission-denied হয়।
    
    final existing = await _requests
        .where('requesterUid', isEqualTo: user.uid)
        .where('targetUid', isEqualTo: targetUid)
        .where('status', whereIn: ['awaiting_payment', 'payment_submitted', 'awaiting_consent', 'ready_to_activate', 'active'])
        .limit(1).get();
    if (existing.docs.isNotEmpty) {
      throw Exception('এই সদস্যের কাছে আপনার একটি চলমান সরাসরি যোগাযোগের আবেদন আছে।');
    }

    final requesterCategory = _category(requesterProfession);
    final targetCategory = _category(targetProfession);
    final fees = await _db.collection('settings').doc('contact_fees').get();
    final feeMap = fees.data()?['directContactFees'];
    final rawFee = feeMap is Map ? feeMap[targetCategory] : null;
    if (rawFee is! num || rawFee < 0) {
      throw Exception('প্রাপকের পেশার জন্য অ্যাডমিন এখনো সরাসরি যোগাযোগের হাদীয়া নির্ধারণ করেননি।');
    }
    final fee = rawFee.toInt();

    final ref = _requests.doc();
    await ref.set({
      'requesterUid': user.uid,
      'targetUid': targetUid,
      'requesterName': requester['name'] ?? '',
      'targetName': target['name'] ?? '',
      'requesterProfession': requesterProfession,
      'requesterCategory': requesterCategory,
      'targetProfession': targetProfession,
      'targetCategory': _category(targetProfession),
      'fee': fee,
      'paymentStatus': fee == 0 ? 'verified' : 'pending',
      'paymentMethod': fee == 0 ? 'free' : null,
      'paymentTrxId': null,
      'recipientConsent': false,
      'recipientRejected': false,
      'status': fee == 0 ? 'awaiting_consent' : 'awaiting_payment',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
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
      'status': data['recipientConsent'] == true
          ? 'payment_submitted'
          : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> giveConsent({
    required String requestId,
    required bool consent,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['targetUid'] != user.uid) {
      throw Exception('শুধু প্রাপক সম্মতি দিতে পারবেন।');
    }
    if (data['status'] == 'active') throw Exception('সরাসরি যোগাযোগ ইতোমধ্যে চালু হয়েছে।');
    await ref.update({
      'recipientConsent': consent,
      'recipientRejected': !consent,
      'recipientConsentAt': consent ? FieldValue.serverTimestamp() : null,
      'recipientRejectedAt': consent ? null : FieldValue.serverTimestamp(),
      'status': consent
          ? (data['paymentStatus'] == 'verified' ? 'ready_to_activate' : 'awaiting_payment')
          : 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> verifyPayment({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন পেমেন্ট যাচাই করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if ((data['paymentTrxId'] ?? '').toString().trim().isEmpty &&
        (data['fee'] ?? 0) > 0) {
      throw Exception('পেমেন্ট TrxID পাওয়া যায়নি।');
    }
    final consent = data['recipientConsent'] == true;
    await ref.update({
      'paymentStatus': 'verified',
      'paymentVerifiedAt': FieldValue.serverTimestamp(),
      'status': consent ? 'ready_to_activate' : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelRequest({
    required String requestId,
    required String reason,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন আবেদন বাতিল করতে পারবেন।');
    }
    final cleanReason = reason.trim();
    if (cleanReason.length < 3 || cleanReason.length > 300) {
      throw Exception('বাতিলের কারণ ৩ থেকে ৩০০ অক্ষরের মধ্যে লিখুন।');
    }

    final ref = _requests.doc(requestId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(ref);
      if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
      final data = doc.data()!;
      if (data['status'] == 'active') {
        throw Exception('চালু হওয়া যোগাযোগের আবেদন বাতিল করা যাবে না।');
      }
      if (data['status'] == 'cancelled') {
        throw Exception('আবেদনটি আগেই বাতিল করা হয়েছে।');
      }
      if (data['paymentStatus'] != 'verified') {
        throw Exception('পেমেন্ট যাচাই সম্পন্ন হওয়ার পর আবেদন বাতিল করা যাবে।');
      }
      transaction.update(ref, {
        'status': 'cancelled',
        'adminCancelReason': cleanReason,
        'adminCancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> activateDirectChat({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন সরাসরি যোগাযোগ চালু করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['paymentStatus'] != 'verified' || data['recipientConsent'] != true ||
        data['recipientRejected'] == true) {
      throw Exception('আবেদনকারীর পেমেন্ট যাচাই ও প্রাপকের সম্মতি—দুটিই প্রয়োজন।');
    }
    final requesterUid = data['requesterUid'].toString();
    final targetUid = data['targetUid'].toString();
    final participants = [requesterUid, targetUid]..sort();
    final chatId = requestId;
    final chatRef = _db.collection('direct_chats').doc(chatId);

    await _db.runTransaction((transaction) async {
      final latest = await transaction.get(ref);
      final latestData = latest.data();
      if (!latest.exists || latestData?['paymentStatus'] != 'verified' ||
          latestData?['recipientConsent'] != true ||
          latestData?['status'] == 'cancelled' ||
          latestData?['status'] == 'rejected' ||
          latestData?['status'] == 'active') {
        throw Exception('পেমেন্ট বা সম্মতির অবস্থা পরিবর্তিত হয়েছে।');
      }
      transaction.set(chatRef, {
        'participants': participants,
        'requesterUid': requesterUid,
        'targetUid': targetUid,
        'directContactRequestId': requestId,
        'status': 'active',
        'adminCanReadMessages': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(ref, {
        'status': 'active',
        'directChatId': chatId,
        'activatedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return chatId;
  }
}
).hasMatch(cleanTrx)) {
      throw Exception('সঠিক TrxID দিন: ৮–২০ অক্ষর, ইংরেজি অক্ষর ও সংখ্যা থাকতে হবে।');
    }

    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('সরাসরি যোগাযোগের আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['requesterUid'] != user.uid) {
      throw Exception('শুধু আবেদনকারী নিজের পেমেন্ট জমা দিতে পারবেন।');
    }
    if (data['paymentStatus'] == 'verified') {
      throw Exception('আপনার পেমেন্ট ইতোমধ্যে যাচাই হয়েছে।');
    }
    await ref.update({
      'paymentStatus': 'payment_submitted',
      'paymentMethod': method,
      'paymentTrxId': cleanTrx,
      'paymentSubmittedAt': FieldValue.serverTimestamp(),
      'status': data['recipientConsent'] == true
          ? 'payment_submitted'
          : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> giveConsent({
    required String requestId,
    required bool consent,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['targetUid'] != user.uid) {
      throw Exception('শুধু প্রাপক সম্মতি দিতে পারবেন।');
    }
    if (data['status'] == 'active') throw Exception('সরাসরি যোগাযোগ ইতোমধ্যে চালু হয়েছে।');
    await ref.update({
      'recipientConsent': consent,
      'recipientRejected': !consent,
      'recipientConsentAt': consent ? FieldValue.serverTimestamp() : null,
      'recipientRejectedAt': consent ? null : FieldValue.serverTimestamp(),
      'status': consent
          ? (data['paymentStatus'] == 'verified' ? 'ready_to_activate' : 'awaiting_payment')
          : 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> verifyPayment({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন পেমেন্ট যাচাই করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if ((data['paymentTrxId'] ?? '').toString().trim().isEmpty &&
        (data['fee'] ?? 0) > 0) {
      throw Exception('পেমেন্ট TrxID পাওয়া যায়নি।');
    }
    final consent = data['recipientConsent'] == true;
    await ref.update({
      'paymentStatus': 'verified',
      'paymentVerifiedAt': FieldValue.serverTimestamp(),
      'status': consent ? 'ready_to_activate' : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelRequest({
    required String requestId,
    required String reason,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন আবেদন বাতিল করতে পারবেন।');
    }
    final cleanReason = reason.trim();
    if (cleanReason.length < 3 || cleanReason.length > 300) {
      throw Exception('বাতিলের কারণ ৩ থেকে ৩০০ অক্ষরের মধ্যে লিখুন।');
    }

    final ref = _requests.doc(requestId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(ref);
      if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
      final data = doc.data()!;
      if (data['status'] == 'active') {
        throw Exception('চালু হওয়া যোগাযোগের আবেদন বাতিল করা যাবে না।');
      }
      if (data['status'] == 'cancelled') {
        throw Exception('আবেদনটি আগেই বাতিল করা হয়েছে।');
      }
      if (data['paymentStatus'] != 'verified') {
        throw Exception('পেমেন্ট যাচাই সম্পন্ন হওয়ার পর আবেদন বাতিল করা যাবে।');
      }
      transaction.update(ref, {
        'status': 'cancelled',
        'adminCancelReason': cleanReason,
        'adminCancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> activateDirectChat({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন সরাসরি যোগাযোগ চালু করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['paymentStatus'] != 'verified' || data['recipientConsent'] != true ||
        data['recipientRejected'] == true) {
      throw Exception('আবেদনকারীর পেমেন্ট যাচাই ও প্রাপকের সম্মতি—দুটিই প্রয়োজন।');
    }
    final requesterUid = data['requesterUid'].toString();
    final targetUid = data['targetUid'].toString();
    final participants = [requesterUid, targetUid]..sort();
    final chatId = requestId;
    final chatRef = _db.collection('direct_chats').doc(chatId);

    await _db.runTransaction((transaction) async {
      final latest = await transaction.get(ref);
      final latestData = latest.data();
      if (!latest.exists || latestData?['paymentStatus'] != 'verified' ||
          latestData?['recipientConsent'] != true ||
          latestData?['status'] == 'cancelled' ||
          latestData?['status'] == 'rejected' ||
          latestData?['status'] == 'active') {
        throw Exception('পেমেন্ট বা সম্মতির অবস্থা পরিবর্তিত হয়েছে।');
      }
      transaction.set(chatRef, {
        'participants': participants,
        'requesterUid': requesterUid,
        'targetUid': targetUid,
        'directContactRequestId': requestId,
        'status': 'active',
        'adminCanReadMessages': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(ref, {
        'status': 'active',
        'directChatId': chatId,
        'activatedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return chatId;
  }
}
).hasMatch(cleanTrx)) {
      throw Exception(expectedLength == 10
          ? 'সঠিক ১০ অক্ষরের বিকাশ TrxID দিন।'
          : expectedLength == 8
              ? 'সঠিক ৮ অক্ষরের নগদ TrxID দিন।'
              : 'সঠিক পেমেন্ট মাধ্যম নির্বাচন করুন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('সরাসরি যোগাযোগের আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['requesterUid'] != user.uid) {
      throw Exception('শুধু আবেদনকারী নিজের পেমেন্ট জমা দিতে পারবেন।');
    }
    if (data['status'] == 'cancelled' || data['status'] == 'rejected') {
      throw Exception('বাতিল বা প্রত্যাখ্যাত আবেদনে পেমেন্ট দেওয়া যাবে না।');
    }
    final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
    if (fee <= 0) throw Exception('এই আবেদনে পেমেন্ট প্রয়োজন নেই।');
    if (data['paymentStatus'] == 'verified') {
      throw Exception('আপনার পেমেন্ট ইতোমধ্যে যাচাই হয়েছে।');
    }
    if ((data['paymentTrxId'] ?? '').toString().trim().isNotEmpty) {
      throw Exception('পেমেন্টের TrxID ইতোমধ্যে জমা হয়েছে।');
    }
    await ref.update({
      'paymentStatus': 'payment_submitted',
      'paymentMethod': method,
      'paymentTrxId': cleanTrx,
      'paymentSubmittedAt': FieldValue.serverTimestamp(),
      'status': data['recipientConsent'] == true
          ? 'payment_submitted'
          : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> giveConsent({
    required String requestId,
    required bool consent,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['targetUid'] != user.uid) {
      throw Exception('শুধু প্রাপক সম্মতি দিতে পারবেন।');
    }
    if (data['status'] == 'active') throw Exception('সরাসরি যোগাযোগ ইতোমধ্যে চালু হয়েছে।');
    await ref.update({
      'recipientConsent': consent,
      'recipientRejected': !consent,
      'recipientConsentAt': consent ? FieldValue.serverTimestamp() : null,
      'recipientRejectedAt': consent ? null : FieldValue.serverTimestamp(),
      'status': consent
          ? (data['paymentStatus'] == 'verified' ? 'ready_to_activate' : 'awaiting_payment')
          : 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> verifyPayment({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন পেমেন্ট যাচাই করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if ((data['paymentTrxId'] ?? '').toString().trim().isEmpty &&
        (data['fee'] ?? 0) > 0) {
      throw Exception('পেমেন্ট TrxID পাওয়া যায়নি।');
    }
    final consent = data['recipientConsent'] == true;
    await ref.update({
      'paymentStatus': 'verified',
      'paymentVerifiedAt': FieldValue.serverTimestamp(),
      'status': consent ? 'ready_to_activate' : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelRequest({
    required String requestId,
    required String reason,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন আবেদন বাতিল করতে পারবেন।');
    }
    final cleanReason = reason.trim();
    if (cleanReason.length < 3 || cleanReason.length > 300) {
      throw Exception('বাতিলের কারণ ৩ থেকে ৩০০ অক্ষরের মধ্যে লিখুন।');
    }

    final ref = _requests.doc(requestId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(ref);
      if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
      final data = doc.data()!;
      if (data['status'] == 'active') {
        throw Exception('চালু হওয়া যোগাযোগের আবেদন বাতিল করা যাবে না।');
      }
      if (data['status'] == 'cancelled') {
        throw Exception('আবেদনটি আগেই বাতিল করা হয়েছে।');
      }
      if (data['paymentStatus'] != 'verified') {
        throw Exception('পেমেন্ট যাচাই সম্পন্ন হওয়ার পর আবেদন বাতিল করা যাবে।');
      }
      transaction.update(ref, {
        'status': 'cancelled',
        'adminCancelReason': cleanReason,
        'adminCancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> activateDirectChat({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন সরাসরি যোগাযোগ চালু করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['paymentStatus'] != 'verified' || data['recipientConsent'] != true ||
        data['recipientRejected'] == true) {
      throw Exception('আবেদনকারীর পেমেন্ট যাচাই ও প্রাপকের সম্মতি—দুটিই প্রয়োজন।');
    }
    final requesterUid = data['requesterUid'].toString();
    final targetUid = data['targetUid'].toString();
    final participants = [requesterUid, targetUid]..sort();
    final chatId = requestId;
    final chatRef = _db.collection('direct_chats').doc(chatId);

    await _db.runTransaction((transaction) async {
      final latest = await transaction.get(ref);
      final latestData = latest.data();
      if (!latest.exists || latestData?['paymentStatus'] != 'verified' ||
          latestData?['recipientConsent'] != true ||
          latestData?['status'] == 'cancelled' ||
          latestData?['status'] == 'rejected' ||
          latestData?['status'] == 'active') {
        throw Exception('পেমেন্ট বা সম্মতির অবস্থা পরিবর্তিত হয়েছে।');
      }
      transaction.set(chatRef, {
        'participants': participants,
        'requesterUid': requesterUid,
        'targetUid': targetUid,
        'directContactRequestId': requestId,
        'status': 'active',
        'adminCanReadMessages': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(ref, {
        'status': 'active',
        'directChatId': chatId,
        'activatedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return chatId;
  }
}
).hasMatch(cleanTrx)) {
      throw Exception('সঠিক TrxID দিন: ৮–২০ অক্ষর, ইংরেজি অক্ষর ও সংখ্যা থাকতে হবে।');
    }

    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('সরাসরি যোগাযোগের আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['requesterUid'] != user.uid) {
      throw Exception('শুধু আবেদনকারী নিজের পেমেন্ট জমা দিতে পারবেন।');
    }
    if (data['paymentStatus'] == 'verified') {
      throw Exception('আপনার পেমেন্ট ইতোমধ্যে যাচাই হয়েছে।');
    }
    await ref.update({
      'paymentStatus': 'payment_submitted',
      'paymentMethod': method,
      'paymentTrxId': cleanTrx,
      'paymentSubmittedAt': FieldValue.serverTimestamp(),
      'status': data['recipientConsent'] == true
          ? 'payment_submitted'
          : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> giveConsent({
    required String requestId,
    required bool consent,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['targetUid'] != user.uid) {
      throw Exception('শুধু প্রাপক সম্মতি দিতে পারবেন।');
    }
    if (data['status'] == 'active') throw Exception('সরাসরি যোগাযোগ ইতোমধ্যে চালু হয়েছে।');
    await ref.update({
      'recipientConsent': consent,
      'recipientRejected': !consent,
      'recipientConsentAt': consent ? FieldValue.serverTimestamp() : null,
      'recipientRejectedAt': consent ? null : FieldValue.serverTimestamp(),
      'status': consent
          ? (data['paymentStatus'] == 'verified' ? 'ready_to_activate' : 'awaiting_payment')
          : 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> verifyPayment({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন পেমেন্ট যাচাই করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if ((data['paymentTrxId'] ?? '').toString().trim().isEmpty &&
        (data['fee'] ?? 0) > 0) {
      throw Exception('পেমেন্ট TrxID পাওয়া যায়নি।');
    }
    final consent = data['recipientConsent'] == true;
    await ref.update({
      'paymentStatus': 'verified',
      'paymentVerifiedAt': FieldValue.serverTimestamp(),
      'status': consent ? 'ready_to_activate' : 'awaiting_consent',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelRequest({
    required String requestId,
    required String reason,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন আবেদন বাতিল করতে পারবেন।');
    }
    final cleanReason = reason.trim();
    if (cleanReason.length < 3 || cleanReason.length > 300) {
      throw Exception('বাতিলের কারণ ৩ থেকে ৩০০ অক্ষরের মধ্যে লিখুন।');
    }

    final ref = _requests.doc(requestId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(ref);
      if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
      final data = doc.data()!;
      if (data['status'] == 'active') {
        throw Exception('চালু হওয়া যোগাযোগের আবেদন বাতিল করা যাবে না।');
      }
      if (data['status'] == 'cancelled') {
        throw Exception('আবেদনটি আগেই বাতিল করা হয়েছে।');
      }
      if (data['paymentStatus'] != 'verified') {
        throw Exception('পেমেন্ট যাচাই সম্পন্ন হওয়ার পর আবেদন বাতিল করা যাবে।');
      }
      transaction.update(ref, {
        'status': 'cancelled',
        'adminCancelReason': cleanReason,
        'adminCancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> activateDirectChat({required String requestId}) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন সরাসরি যোগাযোগ চালু করতে পারবেন।');
    }
    final ref = _requests.doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদন পাওয়া যায়নি।');
    final data = doc.data()!;
    if (data['paymentStatus'] != 'verified' || data['recipientConsent'] != true ||
        data['recipientRejected'] == true) {
      throw Exception('আবেদনকারীর পেমেন্ট যাচাই ও প্রাপকের সম্মতি—দুটিই প্রয়োজন।');
    }
    final requesterUid = data['requesterUid'].toString();
    final targetUid = data['targetUid'].toString();
    final participants = [requesterUid, targetUid]..sort();
    final chatId = requestId;
    final chatRef = _db.collection('direct_chats').doc(chatId);

    await _db.runTransaction((transaction) async {
      final latest = await transaction.get(ref);
      final latestData = latest.data();
      if (!latest.exists || latestData?['paymentStatus'] != 'verified' ||
          latestData?['recipientConsent'] != true ||
          latestData?['status'] == 'cancelled' ||
          latestData?['status'] == 'rejected' ||
          latestData?['status'] == 'active') {
        throw Exception('পেমেন্ট বা সম্মতির অবস্থা পরিবর্তিত হয়েছে।');
      }
      transaction.set(chatRef, {
        'participants': participants,
        'requesterUid': requesterUid,
        'targetUid': targetUid,
        'directContactRequestId': requestId,
        'status': 'active',
        'adminCanReadMessages': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(ref, {
        'status': 'active',
        'directChatId': chatId,
        'activatedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return chatId;
  }
}
