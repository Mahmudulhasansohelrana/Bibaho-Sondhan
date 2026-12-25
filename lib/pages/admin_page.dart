
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/contact_fee_service.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  static const String adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _biodataSubscription;

  bool _firstSnapshotReceived = false;

  @override
  void initState() {
    super.initState();
    _listenForNewBiodata();
  }

  void _listenForNewBiodata() {
    _biodataSubscription = FirebaseFirestore.instance
        .collection('biodata')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((snapshot) {
      if (!_firstSnapshotReceived) {
        _firstSnapshotReceived = true;
        return;
      }

      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          final name = data?['name']?.toString() ?? 'নতুন সদস্য';

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;

            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 6),
                  content: Text(
                    'নতুন বায়োডাটা জমা পড়েছে: $name',
                  ),
                  action: SnackBarAction(
                    label: 'দেখুন',
                    onPressed: () {},
                  ),
                ),
              );
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _biodataSubscription?.cancel();
    super.dispose();
  }

  Future<void> approveBiodata(String uid) async {
    await FirebaseFirestore.instance.collection('biodata').doc(uid).update({
      'status': 'approved',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> verifyPayment(String requestId) async {
    await FirebaseFirestore.instance
        .collection('contact_requests')
        .doc(requestId)
        .update({
      'paymentStatus': 'verified',
      'status': 'awaiting_recipient',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Widget info(String title, dynamic value) {
    return ListTile(
      dense: true,
      title: Text(title),
      subtitle: Text(
        value?.toString().isNotEmpty == true
            ? value.toString()
            : 'উল্লেখ নেই',
      ),
    );
  }

  Widget biodataSection(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('biodata')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('বায়োডাটা লোড করা যায়নি।');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'বায়োডাটা অনুমোদন',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('অনুমোদনের অপেক্ষায় বায়োডাটা নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();

              return Card(
                margin: const EdgeInsets.only(top: 10),
                child: ExpansionTile(
                  title: Text(data['name']?.toString() ?? 'নাম নেই'),
                  subtitle: Text(
                    'বয়স: ${data['age'] ?? '-'} | '
                    '${data['gender'] ?? ''}\n'
                    'জেলা: ${data['district'] ?? '-'}',
                  ),
                  children: [
                    const Divider(),
                    const ListTile(
                      title: Text(
                        'ব্যক্তিগত তথ্য',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    info('উপজেলা', data['upazila']),
                    info('শিক্ষাগত যোগ্যতা', data['education']),
                    info('বৈবাহিক অবস্থা', data['maritalStatus']),
                    info('পেশা', data['profession']),
                    info('গায়ের রং', data['complexion']),
                    info('উচ্চতা', data['height']),
                    const Divider(),
                    const ListTile(
                      title: Text(
                        'পারিবারিক তথ্য',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    info('বাবার নাম', data['fatherName']),
                    info('বাবার পেশা', data['fatherProfession']),
                    info('মায়ের নাম', data['motherName']),
                    info('মায়ের পেশা', data['motherProfession']),
                    info('ভাই-বোনের সংখ্যা', data['siblingsCount']),
                    info('পরিবারে অবস্থান', data['birthOrder']),
                    info(
                      'পারিবারিক আর্থিক অবস্থা',
                      data['familyFinancialCondition'],
                    ),
                    info('পরিবারের ধরন', data['familyType']),
                    const Divider(),
                    const ListTile(
                      title: Text(
                        'পেশাগত তথ্য',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    info('কাজের ধরন', data['jobType']),
                    info('প্রতিষ্ঠানের নাম', data['institution']),
                    info('পদবি', data['designation']),
                    const Divider(),
                    const ListTile(
                      title: Text(
                        'পাত্র/পাত্রী পছন্দ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    info('পছন্দের বিবরণ', data['preferredPartner']),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            try {
                              await approveBiodata(doc.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('বায়োডাটা অনুমোদিত হয়েছে।'),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('সমস্যা: $e')),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.check_circle),
                          label: const Text('বায়োডাটা অনুমোদন করুন'),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget paymentSection(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('contact_requests')
          .where('status', isEqualTo: 'payment_submitted')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('পেমেন্টের তথ্য লোড করা যায়নি।');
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
              'পেমেন্ট যাচাই',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('যাচাইয়ের অপেক্ষায় পেমেন্ট নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('প্রাপক: ${data['targetName'] ?? ''}'),
                      Text('ফি: ${data['fee'] ?? 0} টাকা'),
                      Text('মাধ্যম: ${data['paymentMethod'] ?? ''}'),
                      SelectableText(
                        'TrxID: ${data['paymentTrxId'] ?? ''}',
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            try {
                              await verifyPayment(doc.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'পেমেন্ট যাচাই করে অনুমোদন করা হয়েছে।',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('সমস্যা: $e')),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.verified),
                          label: const Text('পেমেন্ট যাচাই ও অনুমোদন'),
                        ),
                      ),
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

  Widget reportSection(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('reports')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('রিপোর্ট লোড করা যায়নি।');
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
              'সদস্যদের রিপোর্ট',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('নতুন কোনো রিপোর্ট নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('অভিযুক্ত সদস্য: ${data['targetUid'] ?? ''}'),
                      Text('রিপোর্টকারী: ${data['reporterUid'] ?? ''}'),
                      Text('কারণ: ${data['reason'] ?? ''}'),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            try {
                              await doc.reference.update({
                                'status': 'reviewed',
                                'updatedAt': FieldValue.serverTimestamp(),
                              });

                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'রিপোর্ট পর্যালোচনা সম্পন্ন হয়েছে।',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('সমস্যা: $e')),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.done),
                          label: const Text('পর্যালোচনা সম্পন্ন'),
                        ),
                      ),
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != adminUid) {
      return const Scaffold(
        body: Center(child: Text('আপনার অ্যাডমিন অনুমতি নেই।')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('অ্যাডমিন প্যানেল'),
        backgroundColor: const Color(0xFF087B56),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const ContactFeeSettingsSection(),
          biodataSection(context),
          paymentSection(context),
          reportSection(context),
          const AccountDeletionRequestsSection(),
        ],
      ),
    );
  }
}

// অ্যাকাউন্ট মুছে ফেলার অনুরোধ পরিচালনা
class AccountDeletionRequestsSection extends StatelessWidget {
  const AccountDeletionRequestsSection({super.key});

  Future<void> updateStatus(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> doc,
    String status,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('অনুরোধের অবস্থা পরিবর্তন'),
        content: Text(
          status == 'completed'
              ? 'সদস্যের প্রয়োজনীয় তথ্য ও অ্যাকাউন্ট মুছে ফেলার কাজ শেষ হয়েছে কি? নিশ্চিত হলে সম্পন্ন করুন।'
              : 'আপনি কি এই অনুরোধটি বাতিল করতে চান?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('ফিরে যান'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('নিশ্চিত করুন'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await doc.reference.update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'completed'
                ? 'অনুরোধ সম্পন্ন হিসেবে চিহ্নিত হয়েছে।'
                : 'অনুরোধটি বাতিল করা হয়েছে।',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('সমস্যা হয়েছে: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('account_deletion_requests')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'অ্যাকাউন্ট মুছে ফেলার অনুরোধ লোড করা যায়নি।',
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
              'অ্যাকাউন্ট মুছে ফেলার অনুরোধ',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('নতুন কোনো অনুরোধ নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();

              return Card(
                margin: const EdgeInsets.only(top: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'সদস্যের অ্যাকাউন্ট UID:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SelectableText(
                        data['userId']?.toString() ?? doc.id,
                      ),
                      const SizedBox(height: 8),
                      const Text('অবস্থা: অপেক্ষমাণ'),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => updateStatus(
                            context,
                            doc,
                            'completed',
                          ),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('অনুরোধ সম্পন্ন'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => updateStatus(
                            context,
                            doc,
                            'rejected',
                          ),
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('অনুরোধ বাতিল'),
                        ),
                      ),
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

// যোগাযোগ ফি নির্ধারণ
class ContactFeeSettingsSection extends StatefulWidget {
  const ContactFeeSettingsSection({super.key});

  @override
  State<ContactFeeSettingsSection> createState() =>
      _ContactFeeSettingsSectionState();
}

class _ContactFeeSettingsSectionState
    extends State<ContactFeeSettingsSection> {
  final ContactFeeService _service = ContactFeeService();
  final Map<String, TextEditingController> _controllers = {};

  static const List<String> categories = [
    'চাকরিজীবী',
    'ব্যবসায়ী',
    'শিক্ষার্থী',
    'বেকার',
  ];

  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadFees();
  }

  Future<void> loadFees() async {
    try {
      final fees = await _service.getAllFees();

      if (!mounted) return;

      for (final category in categories) {
        _controllers[category] = TextEditingController(
          text: (fees[category] ??
                  ContactFeeService.defaultFees[category] ??
                  100)
              .toString(),
        );
      }

      setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'ফি লোড করা যায়নি: $e';
      });
    }
  }

  Future<void> saveFees() async {
    final fees = <String, int>{};

    for (final category in categories) {
      final value = int.tryParse(_controllers[category]!.text.trim());

      if (value == null || value < 0) {
        setState(() {
          error = 'প্রতিটি পেশার ফি শূন্য বা তার বেশি পূর্ণসংখ্যায় লিখুন।';
        });
        return;
      }

      fees[category] = value;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await _service.updateFees(fees);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('যোগাযোগ ফি সফলভাবে সংরক্ষণ হয়েছে।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = 'ফি সংরক্ষণ করা যায়নি: $e';
      });
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'যোগাযোগ ফি নির্ধারণ',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'যোগাযোগে আগ্রহী হলে হাদীয়া স্বরূপ ফি পেমেন্ট করুন।',
            ),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (_controllers.isEmpty)
              Text(error ?? 'ফি লোড করা যায়নি।')
            else ...[
              for (final category in categories)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: _controllers[category],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: '$category (টাকা)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: saving ? null : saveFees,
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    saving ? 'সংরক্ষণ হচ্ছে...' : 'ফি সংরক্ষণ করুন',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
