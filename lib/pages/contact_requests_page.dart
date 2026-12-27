
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/direct_contact_service.dart';
import 'direct_contact_page.dart';

class ContactRequestsPage extends StatelessWidget {
  const ContactRequestsPage({super.key});

  static const String paymentNumber = '01751496505';

  Future<void> _giveConsent(
    BuildContext context,
    String requestId,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('contact_requests')
          .doc(requestId)
          .update({
        'recipientConsent': true,
        'recipientConsentAt': FieldValue.serverTimestamp(),
        'recipientRejected': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('যোগাযোগে সম্মতি দেওয়া হয়েছে।'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সম্মতি দেওয়া যায়নি: $e')),
        );
      }
    }
  }

  Future<void> _rejectRequest(
    BuildContext context,
    String requestId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('অনুরোধ প্রত্যাখ্যান করবেন?'),
        content: const Text(
          'প্রত্যাখ্যান করলে এই আবেদনের মাধ্যমে যোগাযোগ চালু হবে না।',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('ফিরে যান'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('প্রত্যাখ্যান করুন'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('contact_requests')
          .doc(requestId)
          .update({
        'recipientConsent': false,
        'recipientRejected': true,
        'recipientRejectedAt': FieldValue.serverTimestamp(),
        'status': 'rejected',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('যোগাযোগের অনুরোধ প্রত্যাখ্যান করা হয়েছে।'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('প্রত্যাখ্যান করা যায়নি: $e')),
        );
      }
    }
  }

  Future<void> _submitConsentPayment(
    BuildContext context,
    String requestId,
    int fee,
  ) async {
    if (fee <= 0) return;

    String method = 'বিকাশ';
    final trxController = TextEditingController();

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setState) {
              return AlertDialog(
                title: const Text('সম্মতির হাদীয়া জমা দিন'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'সম্মতির হাদীয়া: $fee টাকা',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: method,
                        decoration: const InputDecoration(
                          labelText: 'পেমেন্ট মাধ্যম',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'বিকাশ',
                            child: Text('বিকাশ'),
                          ),
                          DropdownMenuItem(
                            value: 'নগদ',
                            child: Text('নগদ'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => method = value);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      Text('$method পেমেন্ট নম্বর'),
                      const SizedBox(height: 6),
                      const SelectableText(
                        paymentNumber,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            const ClipboardData(
                              text: paymentNumber,
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('নম্বর কপি হয়েছে।'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('নম্বর কপি করুন'),
                      ),
                      Text(
                        '$method থেকে $paymentNumber নম্বরে '
                        '$fee টাকা Send Money করুন।',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: trxController,
                        decoration: const InputDecoration(
                          labelText: 'TrxID লিখুন',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'পেমেন্টের পর সঠিক TrxID জমা দিন। '
                        'অ্যাডমিন যাচাই করে অনুমোদন করবেন।',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, false),
                    child: const Text('বাতিল'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (trxController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('TrxID লিখুন।'),
                          ),
                        );
                        return;
                      }
                      Navigator.pop(dialogContext, true);
                    },
                    child: const Text('জমা দিন'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == true) {
        final user = FirebaseAuth.instance.currentUser;

        if (user == null) {
          throw Exception('প্রথমে লগইন করুন।');
        }

        final ref = FirebaseFirestore.instance
            .collection('contact_requests')
            .doc(requestId);

        final doc = await ref.get();

        if (!doc.exists ||
            doc.data()?['targetUid'] != user.uid ||
            doc.data()?['recipientRejected'] == true ||
            doc.data()?['consentPaymentStatus'] == 'verified') {
          throw Exception('এই আবেদনের পেমেন্ট জমা দেওয়া যাচ্ছে না।');
        }

        await ref.update({
          'consentPaymentMethod': method,
          'consentPaymentTrxId': trxController.text.trim(),
          'consentPaymentSubmittedAt':
              FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'সম্মতির হাদীয়ার তথ্য জমা হয়েছে। যাচাই অপেক্ষমাণ।',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('জমা দেওয়া যায়নি: $e')),
        );
      }
    } finally {
      trxController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('প্রথমে লগইন করুন।')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('যোগাযোগে সম্মতি'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('contact_requests')
            .where('targetUid', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('অনুরোধ লোড করা যায়নি।'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final requests = snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return const Center(
              child: Text(
                'আপনার কাছে এখনো কোনো যোগাযোগের অনুরোধ আসেনি।',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final doc = requests[index];
              final data = doc.data();

              final contactFee = data['contactFee'] is num
                  ? (data['contactFee'] as num).toInt()
                  : (data['fee'] is num
                      ? (data['fee'] as num).toInt()
                      : 0);

              final consentFee = data['consentFee'] is num
                  ? (data['consentFee'] as num).toInt()
                  : 0;

              final consentGiven =
                  data['recipientConsent'] == true;
              final rejected =
                  data['recipientRejected'] == true;
              final consentPaymentStatus =
                  data['consentPaymentStatus'] ?? 'pending';
              final consentTrx =
                  data['consentPaymentTrxId'];

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['requesterName']?.toString() ??
                            'যোগাযোগের আবেদন',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text('আবেদনকারীর হাদীয়া: $contactFee টাকা'),
                      Text('আপনার সম্মতির হাদীয়া: $consentFee টাকা'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7E5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFEAD7A5)),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.volunteer_activism,
                                color: Color(0xFF98702A), size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'হাদীয়ার একটি অংশ দরিদ্র ও অসহায় মানুষের কল্যাণে ব্যয় করা হবে, ইনশাআল্লাহ।',
                                style: TextStyle(fontSize: 11, height: 1.45),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                      Text(
                        rejected
                            ? 'আপনি এই অনুরোধ প্রত্যাখ্যান করেছেন'
                            : consentGiven
                                ? 'আপনি যোগাযোগে সম্মতি দিয়েছেন'
                                : 'আপনার সম্মতির অপেক্ষায়',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: rejected
                              ? Colors.red
                              : consentGiven
                                  ? Colors.green
                                  : Colors.orange,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (!rejected && !consentGiven) ...[
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () =>
                                    _giveConsent(context, doc.id),
                                icon: const Icon(Icons.check_circle),
                                label: const Text('সম্মতি দিন'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _rejectRequest(context, doc.id),
                                icon: const Icon(Icons.close),
                                label: const Text('প্রত্যাখ্যান'),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (!rejected && consentFee > 0) ...[
                        const SizedBox(height: 8),
                        Text(
                          consentPaymentStatus == 'verified'
                              ? 'সম্মতির হাদীয়া: অ্যাডমিন যাচাই করেছেন'
                              : consentTrx != null
                                  ? 'সম্মতির হাদীয়া: যাচাইয়ের অপেক্ষায়'
                                  : 'সম্মতির হাদীয়া এখনো জমা হয়নি',
                        ),
                        if (consentPaymentStatus != 'verified' &&
                            consentTrx == null)
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () =>
                                  _submitConsentPayment(
                                context,
                                doc.id,
                                consentFee,
                              ),
                              icon: const Icon(Icons.payment),
                              label: const Text(
                                'সম্মতির হাদীয়া পেমেন্ট',
                              ),
                            ),
                          ),
                      ],
                      if (!rejected && consentFee == 0)
                        const Text(
                          'সম্মতির জন্য কোনো হাদীয়া নির্ধারিত নেই।',
                          style: TextStyle(color: Colors.green),
                        ),
                      if (!rejected &&
                          consentGiven &&
                          (contactFee == 0 || data['paymentStatus'] == 'verified') &&
                          (consentFee == 0 || consentPaymentStatus == 'verified')) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () async {
                              try {
                                await DirectContactService().createRequest(
                                  contactRequestId: doc.id,
                                );
                                if (!context.mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const DirectContactPage(),
                                  ),
                                );
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('সরাসরি যোগাযোগের আবেদন করা যায়নি: $e')),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.chat),
                            label: const Text('সরাসরি যোগাযোগের আবেদন করুন'),
                          ),
                        ),
                      ],
                      if (consentGiven &&
                          (consentFee == 0 ||
                              consentPaymentStatus == 'verified'))
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'আপনার সম্মতি ও হাদীয়ার শর্ত পূরণ হয়েছে। '
                            'আবেদনকারীর পেমেন্ট যাচাইও সম্পন্ন হলে যোগাযোগ চালু হবে।',
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
