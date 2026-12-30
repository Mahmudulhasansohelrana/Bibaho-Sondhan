import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// মধ্যস্থতাধীন ও সরাসরি যোগাযোগের আলাদা চ্যাট সেবা।
/// সরাসরি চ্যাটে অ্যাডমিনকে participant করা হয় না।
class ContactChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static const String adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';
  static const int maxImageBytes = 5 * 1024 * 1024;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw Exception('প্রথমে লগইন করুন।');
    return user.uid;
  }

  void _validateType(String type) {
    if (type != 'direct' && type != 'mediation') {
      throw ArgumentError('অজানা চ্যাটের ধরন।');
    }
  }

  CollectionReference<Map<String, dynamic>> _messages(
    String type,
    String chatId,
  ) {
    _validateType(type);
    return _db.collection(type == 'direct' ? 'direct_chats' : 'mediation_chats')
        .doc(chatId)
        .collection('messages');
  }

  Future<String> createMediationChat({
    required String contactRequestId,
  }) async {
    if (_uid != adminUid) {
      throw Exception('শুধু অ্যাডমিন মধ্যস্থতাধীন চ্যাট তৈরি করতে পারবেন।');
    }

    // নতুন সরাসরি যোগাযোগ আবেদন আগে পরীক্ষা; পুরোনো মধ্যস্থতা আবেদনও সমর্থিত।
    var request = await _db
        .collection('direct_contact_requests')
        .doc(contactRequestId)
        .get();
    if (!request.exists) {
      request = await _db
          .collection('contact_requests')
          .doc(contactRequestId)
          .get();
    }
    if (!request.exists) throw Exception('যোগাযোগের আবেদন পাওয়া যায়নি।');

    final data = request.data()!;
    final requesterUid = data['requesterUid']?.toString() ?? '';
    final targetUid = data['targetUid']?.toString() ?? '';
    if (requesterUid.isEmpty ||
        targetUid.isEmpty ||
        requesterUid == targetUid ||
        data['paymentStatus'] != 'verified' ||
        data['recipientConsent'] != true ||
        data['recipientRejected'] == true ||
        data['status'] == 'cancelled' ||
        data['status'] == 'rejected') {
      throw Exception('আবেদনকারীর পেমেন্ট যাচাই এবং প্রাপকের সম্মতি—দুটিই সম্পন্ন হতে হবে।');
    }

    final chatId = contactRequestId;
    final ref = _db.collection('mediation_chats').doc(chatId);
    final existingChat = await ref.get();
    if (existingChat.exists) {
      final existing = existingChat.data()!;
      final existingParticipants = List<String>.from(existing['participants'] ?? []);
      if (existing['contactRequestId'] == contactRequestId &&
          existingParticipants.toSet().containsAll([requesterUid, targetUid, adminUid]) &&
          existingParticipants.length == 3 &&
          existing['status'] == 'active') {
        if (request.reference.parent.id == 'direct_contact_requests' &&
            data['mediationChatId'] != chatId) {
          await request.reference.update({
            'mediationChatId': chatId,
            'mediationStartedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        return chatId;
      }
      throw Exception('এই আবেদনের মধ্যস্থতা চ্যাটে অসামঞ্জস্য পাওয়া গেছে।');
    }
    await ref.set({
      'contactRequestId': contactRequestId,
      'participants': [requesterUid, targetUid, adminUid],
      'requesterUid': requesterUid,
      'targetUid': targetUid,
      'adminUid': adminUid,
      'type': 'mediation',
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (request.reference.parent.id == 'direct_contact_requests') {
      await request.reference.update({
        'mediationChatId': chatId,
        'mediationStartedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    return chatId;
  }

  Future<String> otherParticipantUid({
    required String type,
    required String chatId,
  }) async {
    _validateType(type);
    final uid = _uid;
    final chat = await _db
        .collection(type == 'direct' ? 'direct_chats' : 'mediation_chats')
        .doc(chatId)
        .get();
    if (!chat.exists || chat.data()?['status'] != 'active') {
      throw Exception('এই চ্যাটটি সক্রিয় নয়।');
    }
    final data = chat.data()!;
    if (type == 'direct') {
      final requester = data['requesterUid']?.toString() ?? '';
      final target = data['targetUid']?.toString() ?? '';
      if (uid != requester && uid != target) {
        throw Exception('এই চ্যাটে আপনার প্রবেশের অনুমতি নেই।');
      }
      return uid == requester ? target : requester;
    }
    final participants = List<String>.from(data['participants'] ?? []);
    if (!participants.contains(uid)) {
      throw Exception('এই চ্যাটে আপনার প্রবেশের অনুমতি নেই।');
    }
    return participants.firstWhere(
      (participant) => participant != uid && participant != adminUid,
      orElse: () => '',
    );
  }

  Future<bool> isBlockedBetween({
    required String otherUid,
  }) async {
    final uid = _uid;
    if (otherUid.isEmpty || otherUid == adminUid) return false;
    final ownBlock = await _db.collection('users').doc(uid)
        .collection('blocked').doc(otherUid).get();
    final theirBlock = await _db.collection('users').doc(otherUid)
        .collection('blocked').doc(uid).get();
    return ownBlock.exists || theirBlock.exists;
  }

  Future<void> blockParticipant({
    required String otherUid,
  }) async {
    final uid = _uid;
    if (otherUid.isEmpty || otherUid == uid || otherUid == adminUid) {
      throw Exception('এই সদস্যকে ব্লক করা যাবে না।');
    }
    await _db.collection('users').doc(uid)
        .collection('blocked').doc(otherUid).set({
      'blockedUid': otherUid,
      'source': 'direct_chat',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unblockParticipant({
    required String otherUid,
  }) async {
    final uid = _uid;
    await _db.collection('users').doc(uid)
        .collection('blocked').doc(otherUid).delete();
  }

  Future<void> deleteConversationForMe({
    required String type,
    required String chatId,
  }) async {
    if (type != 'direct') {
      throw Exception('এই অপশন শুধু সরাসরি যোগাযোগের চ্যাটে প্রযোজ্য।');
    }
    final uid = _uid;
    final ref = _db.collection('direct_chats').doc(chatId);
    final chat = await ref.get();
    final data = chat.data();
    if (!chat.exists ||
        (data?['requesterUid'] != uid && data?['targetUid'] != uid)) {
      throw Exception('এই কথোপকথন মুছে ফেলার অনুমতি নেই।');
    }
    await ref.update({
      'deletedFor.$uid': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<bool> isParticipantBlocked({
    required String type,
    required String chatId,
  }) async {
    if (type != 'direct') return false;
    final otherUid = await otherParticipantUid(type: type, chatId: chatId);
    return isBlockedBetween(otherUid: otherUid);
  }

  Future<void> _ensureNotBlocked(String otherUid) async {
    if (await isBlockedBetween(otherUid: otherUid)) {
      throw Exception('আপনাদের একজন অন্যজনকে ব্লক করেছেন। মেসেজ পাঠানো বন্ধ।');
    }
  }

  Future<void> sendText({
    required String type,
    required String chatId,
    required String text,
  }) async {
    _validateType(type);
    final message = text.trim();
    if (message.isEmpty || message.length > 2000) {
      throw Exception('মেসেজ ১ থেকে ২০০০ অক্ষরের মধ্যে লিখুন।');
    }

    _validateType(type);
    final uid = _uid;
    final chatRef = _db
        .collection(type == 'direct' ? 'direct_chats' : 'mediation_chats')
        .doc(chatId);
    final chat = await chatRef.get();
    final data = chat.data();

    if (!chat.exists || data?['status'] != 'active') {
      throw Exception('এই চ্যাটটি সক্রিয় নয়।');
    }

    final participants = List<String>.from(data?['participants'] ?? []);
    if (!participants.contains(uid)) {
      throw Exception('এই চ্যাটে আপনার প্রবেশের অনুমতি নেই।');
    }
    if (type == 'direct' && uid == adminUid) {
      throw Exception('সরাসরি ব্যক্তিগত চ্যাটে অ্যাডমিন প্রবেশ করতে পারবেন না।');
    }
    final requesterUid = data?['requesterUid']?.toString() ?? '';
    final targetUid = data?['targetUid']?.toString() ?? '';
    final otherUid = type == 'direct'
        ? (requesterUid == uid ? targetUid : requesterUid)
        : participants.firstWhere((p) => p != uid && p != adminUid, orElse: () => '');
    if (type == 'direct') await _ensureNotBlocked(otherUid);

    await _messages(type, chatId).add({
      'senderUid': uid,
      'type': 'text',
      'text': message,
      'createdAt': FieldValue.serverTimestamp(),
    });
    // সরাসরি ব্যক্তিগত চ্যাটের মূল ডকুমেন্টে মেসেজের লেখা রাখা যাবে না;
    // এতে অ্যাডমিনের metadata access থেকেও কথোপকথন প্রকাশ পাবে না।
    await chatRef.update({
      if (type == 'mediation') 'lastMessage': message,
      'lastSenderUid': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> sendImage({
    required String type,
    required String chatId,
    required XFile image,
  }) async {
    _validateType(type);
    final uid = _uid;
    final chatRef = _db
        .collection(type == 'direct' ? 'direct_chats' : 'mediation_chats')
        .doc(chatId);
    final chat = await chatRef.get();
    final data = chat.data();

    if (!chat.exists || data?['status'] != 'active') {
      throw Exception('এই চ্যাটটি সক্রিয় নয়।');
    }
    final participants = List<String>.from(data?['participants'] ?? []);
    if (!participants.contains(uid) ||
        (type == 'direct' && uid == adminUid)) {
      throw Exception('এই চ্যাটে ছবি পাঠানোর অনুমতি নেই।');
    }
    final requesterUid = data?['requesterUid']?.toString() ?? '';
    final targetUid = data?['targetUid']?.toString() ?? '';
    final otherUid = type == 'direct'
        ? (requesterUid == uid ? targetUid : requesterUid)
        : participants.firstWhere((p) => p != uid && p != adminUid, orElse: () => '');
    if (type == 'direct') await _ensureNotBlocked(otherUid);

    final bytes = await image.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxImageBytes) {
      throw Exception('ছবির আকার সর্বোচ্চ ৫ MB হতে হবে।');
    }

    final extension = image.name.split('.').last.toLowerCase();
    const allowed = ['jpg', 'jpeg', 'png', 'webp'];
    if (!allowed.contains(extension)) {
      throw Exception('শুধু JPG, PNG অথবা WebP ছবি পাঠানো যাবে।');
    }

    final path =
        'chat_media/$type/$chatId/$uid/${DateTime.now().microsecondsSinceEpoch}.$extension';
    final ref = _storage.ref().child(path);
    final metadata = SettableMetadata(
      contentType: extension == 'png'
          ? 'image/png'
          : extension == 'webp'
              ? 'image/webp'
              : 'image/jpeg',
      customMetadata: {
        'chatType': type,
        'chatId': chatId,
        'senderUid': uid,
      },
    );

    await ref.putData(Uint8List.fromList(bytes), metadata);
    await _messages(type, chatId).add({
      'senderUid': uid,
      'type': 'image',
      'storagePath': path,
      'imageName': image.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await chatRef.update({
      if (type == 'mediation') 'lastMessage': 'ছবি পাঠানো হয়েছে',
      'lastSenderUid': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Uint8List?> loadImage(String storagePath) async {
    // getData ব্যবহার করা হয়েছে; download URL/token তৈরি করা হয় না।
    return _storage.ref().child(storagePath).getData(maxImageBytes);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages({
    required String type,
    required String chatId,
  }) async* {
    _validateType(type);
    final uid = _uid;
    final chatRef = _db
        .collection(type == 'direct' ? 'direct_chats' : 'mediation_chats')
        .doc(chatId);
    final chat = await chatRef.get();
    if (!chat.exists) throw Exception('চ্যাটটি পাওয়া যায়নি।');

    Query<Map<String, dynamic>> query = _messages(type, chatId);
    if (type == 'direct') {
      final data = chat.data()!;
      if (data['requesterUid'] != uid && data['targetUid'] != uid) {
        throw Exception('এই চ্যাট দেখার অনুমতি নেই।');
      }
      final deletedFor = data['deletedFor'];
      final cutoff = deletedFor is Map ? deletedFor[uid] : null;
      if (cutoff is Timestamp) {
        query = query.where('createdAt', isGreaterThan: cutoff);
      }
    } else {
      final participants = List<String>.from(chat.data()?['participants'] ?? []);
      if (!participants.contains(uid)) {
        throw Exception('এই চ্যাট দেখার অনুমতি নেই।');
      }
    }
    yield* query.orderBy('createdAt').snapshots();
  }
}
