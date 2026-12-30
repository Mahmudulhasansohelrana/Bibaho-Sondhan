import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/direct_contact_service.dart';
import '../services/contact_chat_service.dart';
import 'contact_chat_page.dart';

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

  Future<void> _openMediation(BuildContext context, String requestId) async {
    try {
      final chatId = await ContactChatService().createMediationChat(
        contactRequestId: requestId,
      );
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ContactChatPage(chatId: chatId, type: 'mediation'),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('মধ্যস্থতা চ্যাট চালু করা যায়নি: $e')),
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

  Future<void> _cancel(BuildContext context, String requestId) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('যোগাযোগের আবেদন বাতিল'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 300,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'বাতিলের কারণ',
            hintText: 'ভুল বা নিয়মবহির্ভূত হওয়ার কারণ লিখুন',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ফিরে যান'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              final value = controller.text.trim();
              if (value.length < 3) return;
              Navigator.pop(dialogContext, value);
            },
            child: const Text('বাতিল নিশ্চিত করুন'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null) return;
    try {
      await DirectContactService().cancelRequest(
        requestId: requestId,
        reason: reason,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('যোগাযোগের আবেদন বাতিল করা হয়েছে।')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('আবেদন বাতিল করা যায়নি: $e')),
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
              final cancelled = data['status'] == 'cancelled';
              final rejected = data['status'] == 'rejected' ||
                  data['recipientRejected'] == true;
              final paymentVerified = paymentStatus == 'verified';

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
                        const Text('অনুরোধ অনুমোদিত; সরাসরি যোগাযোগ চালু আছে।',
                            style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
                      else if (cancelled)
                        Text(
                          'অনুরোধ বাতিল হয়েছে। কারণ: ${data['adminCancelReason'] ?? 'উল্লেখ নেই'}',
                          style: const TextStyle(color: Colors.red),
                        )
                      else if (rejected)
                        const Text('প্রাপক আবেদনটি প্রত্যাখ্যান করেছেন।',
                            style: TextStyle(color: Colors.red))
                      else if (paymentVerified)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (consent) ...[
                              FilledButton.icon(
                                onPressed: () => _openMediation(context, doc.id),
                                icon: const Icon(Icons.forum_outlined),
                                label: const Text('তিন পক্ষের মধ্যস্থতা চ্যাট খুলুন'),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () => _activate(context, doc.id),
                                icon: const Icon(Icons.check_circle),
                                label: const Text('চূড়ান্ত ব্যক্তিগত যোগাযোগ অনুমোদন করুন'),
                              ),
                            ] else
                              const Text('প্রাপকের সম্মতির অপেক্ষায়। সম্মতি পেলে অনুমোদন করা যাবে।'),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => _cancel(context, doc.id),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('অনুরোধ বাতিল করুন'),
                            ),
                          ],
                        )
                      else
                        const Text('পেমেন্ট যাচাই সম্পন্ন হলে অনুমোদন ও বাতিলের অপশন আসবে।'),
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
