import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/direct_contact_service.dart';
import 'contact_chat_page.dart';
import 'contact_chat_page.dart';

class DirectContactPage extends StatelessWidget {
  const DirectContactPage({super.key});

  static const String paymentNumber = '01751496505';
  static const String adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

  Future<void> _submitPayment(
    BuildContext context,
    String requestId,
    int fee,
  ) async {
    String method = 'বিকাশ';
    final trxController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('সরাসরি যোগাযোগের হাদীয়া'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('আপনার হাদীয়া: $fee টাকা',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButtonFormField<String>(
                      value: method,
                      decoration: const InputDecoration(labelText: 'পেমেন্ট মাধ্যম'),
                      items: const [
                        DropdownMenuItem(value: 'বিকাশ', child: Text('বিকাশ')),
                        DropdownMenuItem(value: 'নগদ', child: Text('নগদ')),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => method = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    const SelectableText(paymentNumber,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    TextFormField(
                      controller: trxController,
                      textCapitalization: TextCapitalization.characters,
                      keyboardType: TextInputType.text,
                      maxLength: method == 'বিকাশ' ? 10 : 8,
                      decoration: InputDecoration(
                        labelText: 'TrxID',
                        hintText: method == 'বিকাশ' ? 'যেমন: BAH689196S' : 'নগদের TrxID লিখুন',
                        helperText: method == 'বিকাশ'
                            ? 'বিকাশ TrxID: ১০টি ইংরেজি অক্ষর/সংখ্যা'
                            : 'নগদ TrxID: ৮টি ইংরেজি অক্ষর/সংখ্যা',
                      ),
                      validator: (value) {
                        final trx = (value ?? '').trim().toUpperCase();
                        final expectedLength = method == 'বিকাশ' ? 10 : 8;
                        if (trx.isEmpty) return 'TrxID লিখুন।';
                        if (trx.length != expectedLength ||
                            !RegExp(r'^[A-Z0-9]+$').hasMatch(trx)) {
                          return method == 'বিকাশ'
                              ? 'সঠিক ১০ অক্ষরের বিকাশ TrxID দিন।'
                              : 'সঠিক ৮ অক্ষরের নগদ TrxID দিন।';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('বাতিল'),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() != true) return;
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('জমা দিন'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true) return;
      await DirectContactService().submitPayment(
        requestId: requestId,
        method: method,
        trxId: trxController.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('পেমেন্ট তথ্য জমা হয়েছে; অ্যাডমিন যাচাই করবেন।')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('পেমেন্ট জমা দেওয়া যায়নি: $e')),
        );
      }
    } finally {
      trxController.dispose();
    }
  }

  String _paymentLabel(dynamic status) {
    switch (status) {
      case 'verified':
        return 'যাচাই সম্পন্ন';
      case 'payment_submitted':
        return 'যাচাই অপেক্ষমাণ';
      default:
        return 'পেমেন্ট বাকি';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('প্রথমে লগইন করুন।')));
    }

    final db = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('সরাসরি যোগাযোগ')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('direct_contact_requests')
            .where('requesterUid', isEqualTo: user.uid).snapshots(),
        builder: (context, requesterSnapshot) {
          if (requesterSnapshot.hasError) {
            return const Center(child: Text('সরাসরি যোগাযোগের তথ্য লোড করা যায়নি।'));
          }
          if (!requesterSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('direct_contact_requests')
                .where('targetUid', isEqualTo: user.uid).snapshots(),
            builder: (context, targetSnapshot) {
              if (targetSnapshot.hasError) {
                return const Center(child: Text('সরাসরি যোগাযোগের তথ্য লোড করা যায়নি।'));
              }
              if (!targetSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              final ids = <String>{};
              for (final doc in [...requesterSnapshot.data!.docs, ...targetSnapshot.data!.docs]) {
                if (ids.add(doc.id)) docs.add(doc);
              }
              docs.sort((a, b) {
                final at = a.data()['createdAt'];
                final bt = b.data()['createdAt'];
                final ad = at is Timestamp ? at : Timestamp(0, 0);
                final bd = bt is Timestamp ? bt : Timestamp(0, 0);
                return bd.compareTo(ad);
              });

              if (docs.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'এখনো কোনো সরাসরি যোগাযোগের আবেদন নেই।\n'
                      'বায়োডাটার যোগাযোগ মাধ্যম থেকে সরাসরি যোগাযোগের আবেদন পাঠানো যাবে।',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final isRequester = data['requesterUid'] == user.uid;
                  final myStatus = data['paymentStatus'];
                  final myMethod = data['paymentMethod'];
                  final myTrx = data['paymentTrxId'];
                  final consent = data['recipientConsent'] == true;
                  final rejected = data['recipientRejected'] == true;
                  final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
                  final active = data['status'] == 'active' &&
                      (data['directChatId'] ?? doc.id) != null;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRequester
                                ? 'আপনি সরাসরি যোগাযোগের আবেদন করেছেন'
                                : 'আপনার কাছে সরাসরি যোগাযোগের আবেদন এসেছে',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Text('হাদীয়া: $fee টাকা'),
                          if (isRequester) ...[
                            Text('আপনার পেমেন্ট: ${_paymentLabel(myStatus)}'),
                            if (myMethod != null) Text('মাধ্যম: $myMethod'),
                            if (myTrx != null) Text('TrxID: $myTrx'),
                          ] else ...[
                            Text('আবেদনকারীর পেমেন্ট: ${_paymentLabel(myStatus)}'),
                            Text('আপনার সম্মতি: ${rejected ? 'প্রত্যাখ্যান করেছেন' : consent ? 'সম্মতি দিয়েছেন' : 'অপেক্ষমাণ'}'),
                          ],
                          const SizedBox(height: 10),
                          if ((data['mediationChatId'] ?? '').toString().isNotEmpty)
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ContactChatPage(
                                        chatId: data['mediationChatId'].toString(),
                                        type: 'mediation',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.forum_outlined),
                                label: const Text('অ্যাডমিনের মধ্যস্থতা চ্যাট খুলুন'),
                              ),
                            ),
                          if (active)
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ContactChatPage(
                                        chatId: (data['directChatId'] ?? doc.id).toString(),
                                        type: 'direct',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.chat),
                                label: const Text('সরাসরি চ্যাট খুলুন'),
                              ),
                            )
                          else if (!isRequester && !consent && !rejected)
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      try {
                                        await DirectContactService().giveConsent(
                                          requestId: doc.id,
                                          consent: false,
                                        );
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('প্রত্যাখ্যান করা যায়নি: $e')),
                                          );
                                        }
                                      }
                                    },
                                    child: const Text('প্রত্যাখ্যান'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () async {
                                      try {
                                        await DirectContactService().giveConsent(
                                          requestId: doc.id,
                                          consent: true,
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('সম্মতি দেওয়া হয়েছে।')),
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('সম্মতি দেওয়া যায়নি: $e')),
                                          );
                                        }
                                      }
                                    },
                                    child: const Text('সম্মতি দিন'),
                                  ),
                                ),
                              ],
                            )
                          else if (isRequester && fee > 0 && myStatus != 'verified' &&
                              (myTrx == null || myTrx.toString().isEmpty))
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => _submitPayment(context, doc.id, fee),
                                icon: const Icon(Icons.payment),
                                label: const Text('নিজের হাদীয়া জমা দিন'),
                              ),
                            )
                          else if (isRequester && myStatus == 'verified' && !consent)
                            const Text('প্রাপকের সম্মতির অপেক্ষায়।')
                          else if (isRequester && myStatus == 'payment_submitted')
                            const Text('অ্যাডমিনের পেমেন্ট যাচাইয়ের অপেক্ষায়।')
                          else if (!isRequester && rejected)
                            const Text('আপনি এই আবেদন প্রত্যাখ্যান করেছেন।')
                          else if (!isRequester && consent)
                            const Text('আপনার সম্মতি নথিভুক্ত হয়েছে; আবেদনকারীর পেমেন্ট যাচাই ও অ্যাডমিনের অনুমোদনের অপেক্ষায়।'),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
).hasMatch(trx)) {
                        return 'সঠিক TrxID দিন (৮–২০ অক্ষর, ইংরেজি অক্ষর ও সংখ্যা)।';
                      }
                      return null;
                    },
                  ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('বাতিল'),
              ),
              FilledButton(
                onPressed: () {
                  if (trxController.text.trim().isEmpty) return;
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('জমা দিন'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true) return;
      await DirectContactService().submitPayment(
        requestId: requestId,
        method: method,
        trxId: trxController.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('পেমেন্ট তথ্য জমা হয়েছে; অ্যাডমিন যাচাই করবেন।')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('পেমেন্ট জমা দেওয়া যায়নি: $e')),
        );
      }
    } finally {
      trxController.dispose();
    }
  }

  String _paymentLabel(dynamic status) {
    switch (status) {
      case 'verified':
        return 'যাচাই সম্পন্ন';
      case 'payment_submitted':
        return 'যাচাই অপেক্ষমাণ';
      default:
        return 'পেমেন্ট বাকি';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('প্রথমে লগইন করুন।')));
    }

    final db = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('সরাসরি যোগাযোগ')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('direct_contact_requests')
            .where('requesterUid', isEqualTo: user.uid).snapshots(),
        builder: (context, requesterSnapshot) {
          if (requesterSnapshot.hasError) {
            return const Center(child: Text('সরাসরি যোগাযোগের তথ্য লোড করা যায়নি।'));
          }
          if (!requesterSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('direct_contact_requests')
                .where('targetUid', isEqualTo: user.uid).snapshots(),
            builder: (context, targetSnapshot) {
              if (targetSnapshot.hasError) {
                return const Center(child: Text('সরাসরি যোগাযোগের তথ্য লোড করা যায়নি।'));
              }
              if (!targetSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              final ids = <String>{};
              for (final doc in [...requesterSnapshot.data!.docs, ...targetSnapshot.data!.docs]) {
                if (ids.add(doc.id)) docs.add(doc);
              }
              docs.sort((a, b) {
                final at = a.data()['createdAt'];
                final bt = b.data()['createdAt'];
                final ad = at is Timestamp ? at : Timestamp(0, 0);
                final bd = bt is Timestamp ? bt : Timestamp(0, 0);
                return bd.compareTo(ad);
              });

              if (docs.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'এখনো কোনো সরাসরি যোগাযোগের আবেদন নেই।\n'
                      'বায়োডাটার যোগাযোগ মাধ্যম থেকে সরাসরি যোগাযোগের আবেদন পাঠানো যাবে।',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final isRequester = data['requesterUid'] == user.uid;
                  final myStatus = data['paymentStatus'];
                  final myMethod = data['paymentMethod'];
                  final myTrx = data['paymentTrxId'];
                  final consent = data['recipientConsent'] == true;
                  final rejected = data['recipientRejected'] == true;
                  final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
                  final active = data['status'] == 'active' &&
                      (data['directChatId'] ?? doc.id) != null;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRequester
                                ? 'আপনি সরাসরি যোগাযোগের আবেদন করেছেন'
                                : 'আপনার কাছে সরাসরি যোগাযোগের আবেদন এসেছে',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Text('হাদীয়া: $fee টাকা'),
                          if (isRequester) ...[
                            Text('আপনার পেমেন্ট: ${_paymentLabel(myStatus)}'),
                            if (myMethod != null) Text('মাধ্যম: $myMethod'),
                            if (myTrx != null) Text('TrxID: $myTrx'),
                          ] else ...[
                            Text('আবেদনকারীর পেমেন্ট: ${_paymentLabel(myStatus)}'),
                            Text('আপনার সম্মতি: ${rejected ? 'প্রত্যাখ্যান করেছেন' : consent ? 'সম্মতি দিয়েছেন' : 'অপেক্ষমাণ'}'),
                          ],
                          const SizedBox(height: 10),
                          if ((data['mediationChatId'] ?? '').toString().isNotEmpty)
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ContactChatPage(
                                        chatId: data['mediationChatId'].toString(),
                                        type: 'mediation',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.forum_outlined),
                                label: const Text('অ্যাডমিনের মধ্যস্থতা চ্যাট খুলুন'),
                              ),
                            ),
                          if (active)
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ContactChatPage(
                                        chatId: (data['directChatId'] ?? doc.id).toString(),
                                        type: 'direct',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.chat),
                                label: const Text('সরাসরি চ্যাট খুলুন'),
                              ),
                            )
                          else if (!isRequester && !consent && !rejected)
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      try {
                                        await DirectContactService().giveConsent(
                                          requestId: doc.id,
                                          consent: false,
                                        );
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('প্রত্যাখ্যান করা যায়নি: $e')),
                                          );
                                        }
                                      }
                                    },
                                    child: const Text('প্রত্যাখ্যান'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () async {
                                      try {
                                        await DirectContactService().giveConsent(
                                          requestId: doc.id,
                                          consent: true,
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('সম্মতি দেওয়া হয়েছে।')),
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('সম্মতি দেওয়া যায়নি: $e')),
                                          );
                                        }
                                      }
                                    },
                                    child: const Text('সম্মতি দিন'),
                                  ),
                                ),
                              ],
                            )
                          else if (isRequester && fee > 0 && myStatus != 'verified' &&
                              (myTrx == null || myTrx.toString().isEmpty))
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => _submitPayment(context, doc.id, fee),
                                icon: const Icon(Icons.payment),
                                label: const Text('নিজের হাদীয়া জমা দিন'),
                              ),
                            )
                          else if (isRequester && myStatus == 'verified' && !consent)
                            const Text('প্রাপকের সম্মতির অপেক্ষায়।')
                          else if (isRequester && myStatus == 'payment_submitted')
                            const Text('অ্যাডমিনের পেমেন্ট যাচাইয়ের অপেক্ষায়।')
                          else if (!isRequester && rejected)
                            const Text('আপনি এই আবেদন প্রত্যাখ্যান করেছেন।')
                          else if (!isRequester && consent)
                            const Text('আপনার সম্মতি নথিভুক্ত হয়েছে; আবেদনকারীর পেমেন্ট যাচাই ও অ্যাডমিনের অনুমোদনের অপেক্ষায়।'),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
