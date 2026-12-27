import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// চূড়ান্ত যোগাযোগের আলাদা পেমেন্ট ও সরাসরি চ্যাট চালুর সেবা।
class DirectContactService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

  DocumentReference<Map<String, dynamic>> _requestRef(String id) =>
      _db.collection('direct_contact_requests').doc(id);

  Future<int> getDirectContactFee() async {
    final doc = await _db.collection('settings').doc('contact_fees').get();
    final value = doc.data()?['directContactFee'];
    if (value is! num || value < 0) {
      throw Exception('অ্যাডমিন এখনো চূড়ান্ত যোগাযোগের হাদীয়া নির্ধারণ করেননি।');
    }
    return value.toInt();
  }

  /// আগের যোগাযোগ আবেদনে উভয়ের সম্মতি ও প্রাথমিক পেমেন্ট যাচাই
  /// সম্পন্ন হলেই চূড়ান্ত যোগাযোগের আবেদন তৈরি হবে।
  Future<String> createRequest({
    required String contactRequestId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');

    final source = await _db
        .collection('contact_requests')
        .doc(contactRequestId)
        .get();

    if (!source.exists) throw Exception('যোগাযোগের আবেদন পাওয়া যায়নি।');

    final data = source.data()!;
    final requesterUid = data['requesterUid']?.toString() ?? '';
    final targetUid = data['targetUid']?.toString() ?? '';

    if (user.uid != requesterUid && user.uid != targetUid) {
      throw Exception('এই যোগাযোগ আবেদনের সদস্য আপনি নন।');
    }

    if (requesterUid.isEmpty || targetUid.isEmpty ||
        requesterUid == targetUid) {
      throw Exception('যোগাযোগ আবেদনের তথ্য সঠিক নয়।');
    }

    if (data['status'] == 'cancelled' ||
        data['status'] == 'rejected' ||
        data['recipientRejected'] == true ||
        data['recipientConsent'] != true) {
      throw Exception('উভয় পক্ষের সম্মতি এখনো সম্পন্ন হয়নি।');
    }

    final contactFeeValue = data['contactFee'] ?? data['fee'] ?? 0;
    final consentFeeValue = data['consentFee'] ?? 0;
    final contactFee =
        contactFeeValue is num ? contactFeeValue.toInt() : 0;
    final consentFee =
        consentFeeValue is num ? consentFeeValue.toInt() : 0;

    if ((contactFee > 0 && data['paymentStatus'] != 'verified') ||
        (consentFee > 0 &&
            data['consentPaymentStatus'] != 'verified')) {
      throw Exception('আগের যোগাযোগের প্রয়োজনীয় পেমেন্ট যাচাই হয়নি।');
    }

    final existing = await _db
        .collection('direct_contact_requests')
        .where('contactRequestId', isEqualTo: contactRequestId)
        .where('status', whereIn: [
          'awaiting_payment',
          'payment_submitted',
          'ready_to_activate',
          'active',
        ])
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      return existing.docs.first.id;
    }

    final fee = await getDirectContactFee();
    final now = FieldValue.serverTimestamp();
    final ref = _db.collection('direct_contact_requests').doc();

    await ref.set({
      'contactRequestId': contactRequestId,
      'requesterUid': requesterUid,
      'targetUid': targetUid,
      'fee': fee,
      'requesterPaymentStatus': fee == 0 ? 'verified' : 'pending',
      'targetPaymentStatus': fee == 0 ? 'verified' : 'pending',
      'requesterPaymentMethod': fee == 0 ? 'free' : null,
      'targetPaymentMethod': fee == 0 ? 'free' : null,
      'requesterPaymentTrxId': null,
      'targetPaymentTrxId': null,
      'status': fee == 0 ? 'ready_to_activate' : 'awaiting_payment',
      'createdAt': now,
      'updatedAt': now,
    });

    return ref.id;
  }

  /// উভয় সদস্য কেবল নিজের চূড়ান্ত যোগাযোগের পেমেন্ট জমা দিতে পারবেন।
  Future<void> submitPayment({
    required String requestId,
    required String method,
    required String trxId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');

    final cleanTrx = trxId.trim();
    if (cleanTrx.isEmpty) throw Exception('TrxID লিখুন।');

    final ref = _requestRef(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('চূড়ান্ত যোগাযোগের আবেদন পাওয়া যায়নি।');

    final data = doc.data()!;
    final isRequester = data['requesterUid'] == user.uid;
    final isTarget = data['targetUid'] == user.uid;
    if (!isRequester && !isTarget) {
      throw Exception('এই পেমেন্ট আবেদনের সদস্য আপনি নন।');
    }
    if (data['status'] == 'active') {
      throw Exception('সরাসরি যোগাযোগ ইতোমধ্যে চালু হয়েছে।');
    }

    final statusKey =
        isRequester ? 'requesterPaymentStatus' : 'targetPaymentStatus';
    if (data[statusKey] == 'verified') {
      throw Exception('আপনার পেমেন্ট ইতোমধ্যে যাচাই হয়েছে।');
    }

    final prefix = isRequester ? 'requester' : 'target';
    await ref.update({
      '${prefix}PaymentMethod': method,
      '${prefix}PaymentTrxId': cleanTrx,
      '${prefix}PaymentSubmittedAt': FieldValue.serverTimestamp(),
      'status': 'payment_submitted',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// অ্যাডমিন উভয় পক্ষের পেমেন্ট আলাদাভাবে যাচাই করবেন।
  Future<void> verifyPayment({
    required String requestId,
    required String memberUid,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন পেমেন্ট যাচাই করতে পারবেন।');
    }

    final ref = _requestRef(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('চূড়ান্ত যোগাযোগের আবেদন পাওয়া যায়নি।');

    final data = doc.data()!;
    final isRequester = data['requesterUid'] == memberUid;
    final isTarget = data['targetUid'] == memberUid;
    if (!isRequester && !isTarget) {
      throw Exception('সদস্যের তথ্য এই আবেদনে নেই।');
    }

    final prefix = isRequester ? 'requester' : 'target';
    final statusKey = '${prefix}PaymentStatus';
    final trxKey = '${prefix}PaymentTrxId';
    final trx = data[trxKey]?.toString().trim() ?? '';
    if (trx.isEmpty) throw Exception('সদস্যের TrxID পাওয়া যায়নি।');

    await ref.update({
      statusKey: 'verified',
      '${prefix}PaymentVerifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final latest = await ref.get();
    final latestData = latest.data()!;
    final requesterPaid =
        latestData['requesterPaymentStatus'] == 'verified';
    final targetPaid = latestData['targetPaymentStatus'] == 'verified';

    if (requesterPaid && targetPaid) {
      await ref.update({
        'status': 'ready_to_activate',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// উভয় পেমেন্ট যাচাইয়ের পর অ্যাডমিন সরাসরি চ্যাট চালু করবেন।
  Future<String> activateDirectChat({
    required String requestId,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন সরাসরি যোগাযোগ চালু করতে পারবেন।');
    }

    final ref = _requestRef(requestId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception('চূড়ান্ত যোগাযোগের আবেদন পাওয়া যায়নি।');

    final data = doc.data()!;
    if (data['requesterPaymentStatus'] != 'verified' ||
        data['targetPaymentStatus'] != 'verified') {
      throw Exception('উভয় পক্ষের পেমেন্ট যাচাই সম্পন্ন হয়নি।');
    }

    final requesterUid = data['requesterUid']?.toString() ?? '';
    final targetUid = data['targetUid']?.toString() ?? '';
    if (requesterUid.isEmpty || targetUid.isEmpty) {
      throw Exception('সদস্যদের তথ্য পাওয়া যায়নি।');
    }

    final pair = [requesterUid, targetUid]..sort();
    // প্রতিটি যোগাযোগ আবেদনের জন্য আলাদা চ্যাট; একই দুই সদস্যের
    // একাধিক আবেদন যেন একই ব্যক্তিগত চ্যাটে মিশে না যায়।
    final chatId = requestId;
    final chatRef = _db.collection('direct_chats').doc(chatId);

    await _db.runTransaction((transaction) async {
      final latestRequest = await transaction.get(ref);
      final latestData = latestRequest.data();
      if (!latestRequest.exists ||
          latestData?['requesterPaymentStatus'] != 'verified' ||
          latestData?['targetPaymentStatus'] != 'verified') {
        throw Exception('উভয় পক্ষের পেমেন্ট যাচাই সম্পন্ন হয়নি।');
      }

      final chat = await transaction.get(chatRef);
      if (!chat.exists) {
        transaction.set(chatRef, {
          'participants': pair,
          'requesterUid': requesterUid,
          'targetUid': targetUid,
          'contactRequestId': latestData?['contactRequestId'],
          'directContactRequestId': requestId,
          'status': 'active',
          'adminCanReadMessages': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (chat.data()?['status'] != 'active' ||
          chat.data()?['adminCanReadMessages'] != false) {
        throw Exception('এই ব্যক্তিগত চ্যাটটি নিরাপদ অবস্থায় নেই।');
      }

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
