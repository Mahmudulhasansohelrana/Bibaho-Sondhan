
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/contact_request_service.dart';


class SentContactRequestsPage extends StatelessWidget {
  const SentContactRequestsPage({super.key});

  static const String paymentNumber = '01751496505';

  int _amount(dynamic value) {
    return value is num ? value.toInt() : 0;
  }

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
                title: const Text('যোগাযোগের হাদীয়া জমা দিন'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'প্রাপকের পেশা অনুযায়ী যোগাযোগের হাদীয়া: $fee টাকা',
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
                      Text(
                        '$method থেকে উপরের নম্বরে $fee টাকা Send Money করুন।',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: trxController,
                        textCapitalization: TextCapitalization.characters,
                        keyboardType: TextInputType.text,
                        maxLength: method == 'বিকাশ' ? 10 : 8,
                        decoration: const InputDecoration(
                          labelText: 'TrxID লিখুন',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'টাকা পাঠানোর পর সঠিক TrxID জমা দিন। '
                        'অ্যাডমিন লেনদেন যাচাই করবেন।',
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
                      final trx = trxController.text.trim().toUpperCase();
                      final expectedLength = method == 'বিকাশ' ? 10 : 8;
                      if (trx.length != expectedLength ||
                          !RegExp(r'^[A-Z0-9]+
                    child: const Text('জমা দিন'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result == true) {
        await ContactRequestService().submitPayment(
          requestId: requestId,
          method: method,
          trxId: trxController.text,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('পেমেন্ট তথ্য জমা হয়েছে। যাচাই অপেক্ষমাণ।'),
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
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('আবেদন বাতিল করবেন?'),
        content: const Text(
          'আপনি কি এই যোগাযোগের আবেদন বাতিল করতে চান? '
          'পেমেন্ট করা থাকলে টাকা স্বয়ংক্রিয়ভাবে ফেরত আসবে না।',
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

      final data = doc.data()!;
      final status = data['status'];
      final fee = _amount(data['contactFee'] ?? data['fee']);

      final canCancel = status == 'awaiting_payment' ||
          status == 'payment_submitted' ||
          (fee == 0 && status == 'awaiting_recipient');

      if (!canCancel) {
        throw Exception('এই আবেদনটি এখন আর বাতিল করা যাবে না।');
      }

      // Firestore Rules allow the requester to change only status and updatedAt.
      await ref.update({
        'status': 'cancelled',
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

  String _paymentText(
    int fee,
    dynamic paymentStatus,
    dynamic trxId,
  ) {
    if (fee == 0 || paymentStatus == 'verified') {
      return 'যাচাই সম্পন্ন';
    }
    if (trxId != null && trxId.toString().isNotEmpty) {
      return 'পেমেন্ট যাচাইয়ের অপেক্ষায়';
    }
    return 'পেমেন্ট জমা দেওয়া হয়নি';
  }

  String _statusText(Map<String, dynamic> data) {
    if (data['status'] == 'cancelled') {
      return 'আবেদন বাতিল করা হয়েছে';
    }
    if (data['status'] == 'rejected' ||
        data['recipientRejected'] == true) {
      return 'প্রাপক আবেদন প্রত্যাখ্যান করেছেন';
    }

    final contactFee = _amount(data['contactFee'] ?? data['fee']);
    final consentFee = _amount(data['consentFee']);

    final contactVerified = contactFee == 0 ||
        data['paymentStatus'] == 'verified';

    final consentVerified = consentFee == 0 ||
        data['consentPaymentStatus'] == 'verified';

    if (!contactVerified) return 'আপনার পেমেন্ট যাচাই অপেক্ষমাণ';
    if (data['recipientConsent'] != true) {
      return 'প্রাপকের সম্মতির অপেক্ষায়';
    }
    if (!consentVerified) {
      return 'প্রাপকের হাদীয়া যাচাই অপেক্ষমাণ';
    }

    return 'যোগাযোগের শর্ত পূরণ হয়েছে';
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

              final contactFee =
                  _amount(data['contactFee'] ?? data['fee']);
              final consentFee = _amount(data['consentFee']);

              final status = data['status'];

              final contactVerified = contactFee == 0 ||
                  data['paymentStatus'] == 'verified';

              final consentVerified = consentFee == 0 ||
                  data['consentPaymentStatus'] == 'verified';

              final recipientConsented =
                  data['recipientConsent'] == true;

              final rejected = status == 'rejected' ||
                  data['recipientRejected'] == true;

              final cancelled = status == 'cancelled';

              final paymentAlreadySubmitted =
                  data['paymentTrxId'] != null &&
                  data['paymentTrxId'].toString().isNotEmpty;

              final canSubmitPayment = !cancelled &&
                  !rejected &&
                  contactFee > 0 &&
                  data['paymentStatus'] != 'verified' &&
                  !paymentAlreadySubmitted;

              final canCancel = !cancelled &&
                  !rejected &&
                  (status == 'awaiting_payment' ||
                      status == 'payment_submitted' ||
                      (contactFee == 0 &&
                          status == 'awaiting_recipient'));

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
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
                      const Divider(),

                      const Text(
                        'প্রাপকের পেশা অনুযায়ী যোগাযোগের হাদীয়া',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('প্রাপকের পেশা: ${data['targetProfession'] ?? 'উল্লেখ নেই'}'),
                      Text('পরিমাণ: $contactFee টাকা'),
                      Text(
                        'পেমেন্ট অবস্থা: ${_paymentText(
                          contactFee,
                          data['paymentStatus'],
                          data['paymentTrxId'],
                        )}',
                      ),

                      if (data['paymentMethod'] != null)
                        Text('মাধ্যম: ${data['paymentMethod']}'),
                      if (data['paymentTrxId'] != null)
                        Text('TrxID: ${data['paymentTrxId']}'),

                      const Divider(),

                      const Text(
                        'প্রাপকের সম্মতির হাদীয়া',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('পেশা: ${data['targetProfession'] ?? 'উল্লেখ নেই'}'),
                      Text('পরিমাণ: $consentFee টাকা'),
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
                      Text(
                        'পেমেন্ট অবস্থা: ${_paymentText(
                          consentFee,
                          data['consentPaymentStatus'],
                          data['consentPaymentTrxId'],
                        )}',
                      ),

                      if (data['consentPaymentMethod'] != null)
                        Text('মাধ্যম: ${data['consentPaymentMethod']}'),
                      if (data['consentPaymentTrxId'] != null)
                        Text('TrxID: ${data['consentPaymentTrxId']}'),

                      const Divider(),

                      Text(
                        'প্রাপকের সম্মতি: ${rejected ? 'প্রত্যাখ্যান' : recipientConsented ? 'সম্মতি দিয়েছেন' : 'অপেক্ষমাণ'}',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'সর্বশেষ অবস্থা: ${_statusText(data)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: cancelled || rejected
                              ? Colors.red
                              : Colors.orange,
                        ),
                      ),

                      if (canSubmitPayment) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _submitPayment(
                              context,
                              doc.id,
                              contactFee,
                            ),
                            icon: const Icon(Icons.payment),
                            label: const Text(
                              'যোগাযোগের হাদীয়া পেমেন্ট করুন',
                            ),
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
).hasMatch(trx)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(method == 'বিকাশ'
                                ? 'সঠিক ১০ অক্ষরের বিকাশ TrxID দিন।'
                                : 'সঠিক ৮ অক্ষরের নগদ TrxID দিন।'),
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
            doc.data()?['status'] == 'cancelled' ||
            doc.data()?['status'] == 'rejected') {
          throw Exception('এই আবেদনটির পেমেন্ট জমা দেওয়া যাচ্ছে না।');
        }

        final data = doc.data()!;
        if (data['paymentStatus'] == 'verified' ||
            data['paymentTrxId'] != null) {
          throw Exception('এই পেমেন্টের তথ্য ইতিমধ্যে জমা হয়েছে।');
        }

        await ref.update({
          'paymentStatus': 'payment_submitted',
          'paymentMethod': method,
          'paymentTrxId': trxController.text.trim(),
          'paymentSubmittedAt': FieldValue.serverTimestamp(),
          'status': 'payment_submitted',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('পেমেন্ট তথ্য জমা হয়েছে। যাচাই অপেক্ষমাণ।'),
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
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('আবেদন বাতিল করবেন?'),
        content: const Text(
          'আপনি কি এই যোগাযোগের আবেদন বাতিল করতে চান? '
          'পেমেন্ট করা থাকলে টাকা স্বয়ংক্রিয়ভাবে ফেরত আসবে না।',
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

      final data = doc.data()!;
      final status = data['status'];
      final fee = _amount(data['contactFee'] ?? data['fee']);

      final canCancel = status == 'awaiting_payment' ||
          status == 'payment_submitted' ||
          (fee == 0 && status == 'awaiting_recipient');

      if (!canCancel) {
        throw Exception('এই আবেদনটি এখন আর বাতিল করা যাবে না।');
      }

      // Firestore Rules allow the requester to change only status and updatedAt.
      await ref.update({
        'status': 'cancelled',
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

  String _paymentText(
    int fee,
    dynamic paymentStatus,
    dynamic trxId,
  ) {
    if (fee == 0 || paymentStatus == 'verified') {
      return 'যাচাই সম্পন্ন';
    }
    if (trxId != null && trxId.toString().isNotEmpty) {
      return 'পেমেন্ট যাচাইয়ের অপেক্ষায়';
    }
    return 'পেমেন্ট জমা দেওয়া হয়নি';
  }

  String _statusText(Map<String, dynamic> data) {
    if (data['status'] == 'cancelled') {
      return 'আবেদন বাতিল করা হয়েছে';
    }
    if (data['status'] == 'rejected' ||
        data['recipientRejected'] == true) {
      return 'প্রাপক আবেদন প্রত্যাখ্যান করেছেন';
    }

    final contactFee = _amount(data['contactFee'] ?? data['fee']);
    final consentFee = _amount(data['consentFee']);

    final contactVerified = contactFee == 0 ||
        data['paymentStatus'] == 'verified';

    final consentVerified = consentFee == 0 ||
        data['consentPaymentStatus'] == 'verified';

    if (!contactVerified) return 'আপনার পেমেন্ট যাচাই অপেক্ষমাণ';
    if (data['recipientConsent'] != true) {
      return 'প্রাপকের সম্মতির অপেক্ষায়';
    }
    if (!consentVerified) {
      return 'প্রাপকের হাদীয়া যাচাই অপেক্ষমাণ';
    }

    return 'যোগাযোগের শর্ত পূরণ হয়েছে';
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

              final contactFee =
                  _amount(data['contactFee'] ?? data['fee']);
              final consentFee = _amount(data['consentFee']);

              final status = data['status'];

              final contactVerified = contactFee == 0 ||
                  data['paymentStatus'] == 'verified';

              final consentVerified = consentFee == 0 ||
                  data['consentPaymentStatus'] == 'verified';

              final recipientConsented =
                  data['recipientConsent'] == true;

              final rejected = status == 'rejected' ||
                  data['recipientRejected'] == true;

              final cancelled = status == 'cancelled';

              final paymentAlreadySubmitted =
                  data['paymentTrxId'] != null &&
                  data['paymentTrxId'].toString().isNotEmpty;

              final canSubmitPayment = !cancelled &&
                  !rejected &&
                  contactFee > 0 &&
                  data['paymentStatus'] != 'verified' &&
                  !paymentAlreadySubmitted;

              final canCancel = !cancelled &&
                  !rejected &&
                  (status == 'awaiting_payment' ||
                      status == 'payment_submitted' ||
                      (contactFee == 0 &&
                          status == 'awaiting_recipient'));

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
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
                      const Divider(),

                      const Text(
                        'প্রাপকের পেশা অনুযায়ী যোগাযোগের হাদীয়া',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('প্রাপকের পেশা: ${data['targetProfession'] ?? 'উল্লেখ নেই'}'),
                      Text('পরিমাণ: $contactFee টাকা'),
                      Text(
                        'পেমেন্ট অবস্থা: ${_paymentText(
                          contactFee,
                          data['paymentStatus'],
                          data['paymentTrxId'],
                        )}',
                      ),

                      if (data['paymentMethod'] != null)
                        Text('মাধ্যম: ${data['paymentMethod']}'),
                      if (data['paymentTrxId'] != null)
                        Text('TrxID: ${data['paymentTrxId']}'),

                      const Divider(),

                      const Text(
                        'প্রাপকের সম্মতির হাদীয়া',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('পেশা: ${data['targetProfession'] ?? 'উল্লেখ নেই'}'),
                      Text('পরিমাণ: $consentFee টাকা'),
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
                      Text(
                        'পেমেন্ট অবস্থা: ${_paymentText(
                          consentFee,
                          data['consentPaymentStatus'],
                          data['consentPaymentTrxId'],
                        )}',
                      ),

                      if (data['consentPaymentMethod'] != null)
                        Text('মাধ্যম: ${data['consentPaymentMethod']}'),
                      if (data['consentPaymentTrxId'] != null)
                        Text('TrxID: ${data['consentPaymentTrxId']}'),

                      const Divider(),

                      Text(
                        'প্রাপকের সম্মতি: ${rejected ? 'প্রত্যাখ্যান' : recipientConsented ? 'সম্মতি দিয়েছেন' : 'অপেক্ষমাণ'}',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'সর্বশেষ অবস্থা: ${_statusText(data)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: cancelled || rejected
                              ? Colors.red
                              : Colors.orange,
                        ),
                      ),

                      if (canSubmitPayment) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _submitPayment(
                              context,
                              doc.id,
                              contactFee,
                            ),
                            icon: const Icon(Icons.payment),
                            label: const Text(
                              'যোগাযোগের হাদীয়া পেমেন্ট করুন',
                            ),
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
