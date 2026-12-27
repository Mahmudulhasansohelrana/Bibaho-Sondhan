
Future<void> verifyPayment(String requestId) async {
  final ref = FirebaseFirestore.instance
      .collection('contact_requests')
      .doc(requestId);

  final doc = await ref.get();
  if (!doc.exists) throw Exception('আবেদনটি পাওয়া যায়নি।');

  final data = doc.data()!;
  if (data['paymentTrxId'] == null ||
      data['paymentTrxId'].toString().trim().isEmpty) {
    throw Exception('আবেদনকারীর TrxID পাওয়া যায়নি।');
  }

  final updates = <String, dynamic>{
    'paymentStatus': 'verified',
    'requesterPaymentVerifiedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  if (data['status'] == 'payment_submitted') {
    updates['status'] = 'awaiting_recipient';
  }

  await ref.update(updates);
}

Future<void> verifyConsentPayment(String requestId) async {
  final ref = FirebaseFirestore.instance
      .collection('contact_requests')
      .doc(requestId);

  final doc = await ref.get();
  if (!doc.exists) throw Exception('আবেদনটি পাওয়া যায়নি।');

  final data = doc.data()!;
  if (data['consentPaymentTrxId'] == null ||
      data['consentPaymentTrxId'].toString().trim().isEmpty) {
    throw Exception('প্রাপকের TrxID পাওয়া যায়নি।');
  }

  await ref.update({
    'consentPaymentStatus': 'verified',
    'consentPaymentVerifiedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

String _adminDate(dynamic value) {
  if (value is Timestamp) {
    final date = value.toDate();
    return '${date.day}/${date.month}/${date.year} '
        '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
  return 'তথ্য নেই';
}

String _adminPaymentStatus(dynamic fee, dynamic status, dynamic trx) {
  final amount = fee is num ? fee.toInt() : 0;

  if (amount == 0) return 'হাদীয়া প্রয়োজন নেই';
  if (status == 'verified') return 'যাচাই সম্পন্ন';
  if (trx != null && trx.toString().isNotEmpty) {
    return 'যাচাই অপেক্ষমাণ';
  }
  return 'পেমেন্ট জমা হয়নি';
}
