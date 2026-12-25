
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/private_contact_service.dart';

class SentContactRequestsPage extends StatelessWidget {
  const SentContactRequestsPage({super.key});

  static const String paymentNumber = '01751496505';

  Future<void> _submitPayment(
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
                title: const Text('পেমেন্ট তথ্য জমা দিন'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'যোগাযোগ ফি: $fee টাকা',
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
                          labelText: 'পেমেন্ট মাধ্যম নির্বাচন করুন',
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
                      const SizedBox(height: 16),
                      Text(
                        '$method পেমেন্ট নম্বর',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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
                            const ClipboardData(text: paymentNumber),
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
                      const SizedBox(height: 8),
                      Text(
                        '$method থেকে উপরের নম্বরে '
                        '$fee টাকা Send Money করুন।',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: trxController,
                        decoration: const InputDecoration(
                          labelText: 'TrxID লিখুন',
                          hintText: 'লেনদেনের TrxID',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'টাকা পাঠানোর পর সঠিক TrxID জমা দিন। '
                        'অ্যাডমিন লেনদেন যাচাই করে অনুমোদন করবেন।',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, false);
                    },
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
            doc.data()?['requesterUid'] != user.uid ||
            doc.data()?['status'] != 'awaiting_payment') {
          throw Exception('এই আবেদনটির পেমেন্ট জমা দেওয়া যাচ্ছে না।');
        }

        await ref.update({
          'paymentMethod': method,
          'paymentTrxId': trxController.text.trim(),
          'paymentSubmittedAt': FieldValue.serverTimestamp(),
          'status': 'payment_submitted',
        });

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'পেমেন্ট তথ্য জমা হয়েছে। যাচাই অপেক্ষমাণ।',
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

  Future<void> _cancelRequest(
    BuildContext context,
    String requestId,
    Map<String, dynamic> data,
  ) async {
    final hasPayment = data['paymentTrxId'] != null &&
        data['paymentTrxId'].toString().isNotEmpty;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('আবেদন বাতিল করবেন?'),
        content: Text(
          hasPayment
              ? 'আপনি কি এই যোগাযোগের আবেদন বাতিল করতে চান? '
                  'মনে রাখবেন, আবেদন বাতিল করলে পাঠানো টাকা স্বয়ংক্রিয়ভাবে ফেরত আসবে না।'
              : 'আপনি কি এই যোগাযোগের আবেদন বাতিল করতে চান?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('হ্যাঁ, বাতিল করুন'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('প্রথমে লগইন করুন।');
      }

      final ref = FirebaseFirestore.instance
          .collection('contact_requests')
          .doc(requestId);

      final doc = await ref.get();

      if (!doc.exists ||
          doc.data()?['requesterUid'] != user.uid) {
        throw Exception('আবেদনটি পাওয়া যায়নি।');
      }

      final latest = doc.data()!;
      final status = latest['status'];
      final fee = latest['fee'] is num
          ? (latest['fee'] as num).toInt()
          : 0;

      final canCancel = status == 'awaiting_payment' ||
          status == 'payment_submitted' ||
          (fee == 0 && status == 'awaiting_recipient');

      if (!canCancel) {
        throw Exception('এই আবেদনটি এখন আর বাতিল করা যাবে না।');
      }

      await ref.update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('যোগাযোগের আবেদন বাতিল করা হয়েছে।'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('বাতিল করা যায়নি: $e')),
        );
      }
    }
  }

  Future<void> _showPhone(
    BuildContext context,
    String targetUid,
  ) async {
    try {
      final phone = await PrivateContactService()
          .getConsentedPhone(targetUid: targetUid);

      if (!context.mounted) return;

      if (phone == null || phone.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ফোন নম্বর পাওয়া যায়নি।'),
          ),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('যোগাযোগের নম্বর'),
          content: SelectableText(
            phone,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('বন্ধ করুন'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('নম্বর দেখা যায়নি: $e')),
        );
      }
    }
  }

  String statusText(Map<String, dynamic> data) {
    if (data['status'] == 'cancelled') {
      return 'আবেদন বাতিল করা হয়েছে';
    }

    if (data['paymentStatus'] == 'verified') {
      if (data['recipientConsent'] == true) {
        return 'প্রাপক সম্মতি দিয়েছেন';
      }
      return 'প্রাপকের সম্মতির অপেক্ষায়';
    }

    if (data['paymentTrxId'] != null) {
      return 'পেমেন্ট যাচাইয়ের অপেক্ষায়';
    }

    return 'পেমেন্ট জমা দেওয়া হয়নি';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('প্রথমে লগইন করুন।'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('আমার পাঠানো অনুরোধ'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('contact_requests')
            .where('requesterUid', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('তথ্য লোড করা যায়নি।'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final requests = snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return const Center(
              child: Text('আপনি এখনো কোনো অনুরোধ পাঠাননি।'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final doc = requests[index];
              final data = doc.data();

              final fee = data['fee'] is num
                  ? (data['fee'] as num).toInt()
                  : 0;

              final status = data['status'];

              final paymentDone =
                  data['paymentTrxId'] != null ||
                  data['paymentStatus'] == 'verified';

              final canCancel =
                  status == 'awaiting_payment' ||
                  status == 'payment_submitted' ||
                  (fee == 0 && status == 'awaiting_recipient');

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['targetName']?.toString() ??
                            'নাম পাওয়া যায়নি',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('যোগাযোগ ফি: $fee টাকা'),
                      Text('অবস্থা: ${statusText(data)}'),

                      if (fee == 0 && status != 'cancelled')
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'কোনো পেমেন্ট প্রয়োজন নেই।',
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                      if (data['paymentStatus'] == 'verified' &&
                          data['recipientConsent'] == true) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _showPhone(
                              context,
                              data['targetUid'].toString(),
                            ),
                            icon: const Icon(Icons.phone),
                            label: const Text('ফোন নম্বর দেখুন'),
                          ),
                        ),
                      ],

                      if (fee > 0 &&
                          !paymentDone &&
                          status == 'awaiting_payment') ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _submitPayment(
                              context,
                              doc.id,
                              fee,
                            ),
                            icon: const Icon(Icons.payment),
                            label: const Text('পেমেন্ট তথ্য জমা দিন'),
                          ),
                        ),
                      ],

                      if (canCancel) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _cancelRequest(
                              context,
                              doc.id,
                              data,
                            ),
                            icon: const Icon(Icons.cancel_outlined),
                            label: const Text('আবেদন বাতিল করুন'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                          ),
                        ),
                      ],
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
