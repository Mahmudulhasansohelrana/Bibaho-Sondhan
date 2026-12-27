import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/direct_contact_service.dart';

class DirectContactAdminSection extends StatelessWidget {
  const DirectContactAdminSection({super.key});

  static const String adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

  Future<void> _verify(BuildContext context, String requestId) async {
    try {
      await DirectContactService().verifyPayment(requestId: requestId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('আবেদনকারীর পেমেন্ট যাচাই সম্পন্ন হয়েছে।')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('যাচাই করা যায়নি: $e')),
        );
      }
    }
  }

  Future<void> _activate(BuildContext context, String requestId) async {
    try {
      await DirectContactService().activateDirectChat(requestId: requestId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('সরাসরি যোগাযোগ চালু হয়েছে।')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সরাসরি যোগাযোগ চালু করা যায়নি: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != adminUid) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('direct_contact_requests')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Text('সরাসরি যোগাযোগের আবেদন লোড করা যায়নি।'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            const Divider(),
            const Text(
              'সরাসরি যোগাযোগ ব্যবস্থাপনা',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            Text('মোট আবেদন: ${docs.length}'),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('এখনো কোনো সরাসরি যোগাযোগের আবেদন নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();
              final paymentStatus = data['paymentStatus'];
              final trx = data['paymentTrxId']?.toString() ?? '';
              final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
              final consent = data['recipientConsent'] == true;
              final active = data['status'] == 'active';

              return Card(
                margin: const EdgeInsets.only(top: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('আবেদন আইডি: ${doc.id}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('আবেদনকারী: ${data['requesterName'] ?? 'তথ্য নেই'}'),
                      Text('আবেদনকারীর UID: ${data['requesterUid'] ?? ''}'),
                      Text('আবেদনকারীর পেশা: ${data['requesterCategory'] ?? ''}'),
                      Text('হাদীয়া: $fee টাকা'),
                      Text('পেমেন্ট অবস্থা: ${paymentStatus == 'verified' ? 'যাচাই সম্পন্ন' : paymentStatus == 'payment_submitted' ? 'যাচাই অপেক্ষমাণ' : fee == 0 ? 'বিনামূল্যে' : 'পেমেন্ট বাকি'}'),
                      Text('পেমেন্ট মাধ্যম: ${data['paymentMethod'] ?? 'নেই'}'),
                      SelectableText('TrxID: ${trx.isEmpty ? 'নেই' : trx}'),
                      if (paymentStatus == 'payment_submitted' && trx.isNotEmpty)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _verify(context, doc.id),
                            icon: const Icon(Icons.verified),
                            label: const Text('আবেদনকারীর পেমেন্ট যাচাই করুন'),
                          ),
                        ),
                      const Divider(),
                      Text('প্রাপক: ${data['targetName'] ?? 'তথ্য নেই'}'),
                      Text('প্রাপকের UID: ${data['targetUid'] ?? ''}'),
                      Text('প্রাপকের সম্মতি: ${data['recipientRejected'] == true ? 'প্রত্যাখ্যান' : consent ? 'সম্মতি দিয়েছেন' : 'অপেক্ষমাণ'}'),
                      const Divider(),
                      Text('আবেদনের অবস্থা: ${data['status'] ?? 'তথ্য নেই'}'),
                      if (active)
                        const Text('সরাসরি যোগাযোগ চালু আছে।',
                            style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
                      else if (consent && paymentStatus == 'verified')
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _activate(context, doc.id),
                            icon: const Icon(Icons.lock_open),
                            label: const Text('সরাসরি যোগাযোগ চালু করুন'),
                          ),
                        )
                      else
                        const Text('আবেদনকারীর পেমেন্ট যাচাই ও প্রাপকের সম্মতি সম্পন্ন হলে চালু করা যাবে।'),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
