
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


import '../services/contact_fee_service.dart';
import 'direct_contact_admin_section.dart';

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
  late Future<int> _downloadStatsFuture;

  @override
  void initState() {
    super.initState();
    _downloadStatsFuture = _loadTotalApkDownloads();
    _listenForNewBiodata();
  }

  Future<int> _loadTotalApkDownloads() async {
    final response = await http.get(
      Uri.parse(
        'https://api.github.com/repos/Mahmudulhasansohelrana/Bibaho-Sondhan/releases?per_page=100',
      ),
      headers: const {'Accept': 'application/vnd.github+json'},
    );

    if (response.statusCode != 200) {
      throw Exception('ডাউনলোডের তথ্য পাওয়া যায়নি (${response.statusCode})');
    }

    final releases = jsonDecode(response.body) as List<dynamic>;
    var total = 0;

    for (final release in releases) {
      if (release is! Map<String, dynamic>) continue;
      final assets = release['assets'];
      if (assets is! List) continue;

      for (final asset in assets) {
        if (asset is Map<String, dynamic> &&
            asset['name']?.toString().toLowerCase().endsWith('.apk') == true) {
          total += (asset['download_count'] as num?)?.toInt() ?? 0;
        }
      }
    }

    return total;
  }

  Widget downloadStatsSection() {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FutureBuilder<int>(
          future: _downloadStatsFuture,
          builder: (context, snapshot) {
            return Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE5F3EB),
                  child: Icon(
                    Icons.download_rounded,
                    color: Color(0xFF087B56),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'অ্যাপ ডাউনলোড পরিসংখ্যান',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (snapshot.connectionState ==
                          ConnectionState.waiting)
                        const Text('তথ্য লোড হচ্ছে...')
                      else if (snapshot.hasError)
                        const Text(
                          'ডাউনলোডের তথ্য পাওয়া যায়নি। আবার চেষ্টা করুন।',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        )
                      else
                        Text(
                          'মোট APK ডাউনলোড: ${snapshot.data ?? 0}',
                          style: const TextStyle(
                            color: Color(0xFF087B56),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      const Text(
                        'GitHub Releases-এর সব APK সংস্করণের মোট ডাউনলোড',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'রিফ্রেশ',
                  onPressed: () {
                    setState(() {
                      _downloadStatsFuture = _loadTotalApkDownloads();
                    });
                  },
                  icon: const Icon(
                    Icons.refresh,
                    color: Color(0xFF087B56),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> revokeBiodataApproval(
    BuildContext context,
    String uid,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('বায়োডাটার অনুমোদন বাতিল'),
        content: Text(
          'আপনি কি $name-এর বায়োডাটার অনুমোদন বাতিল করতে চান? '
          'বাতিল হলে এটি আর অনুসন্ধানে দেখা যাবে না।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('ফিরে যান'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('অনুমোদন বাতিল করুন'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance.collection('biodata').doc(uid).update({
        'status': 'rejected',
        'approvalRevokedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('বায়োডাটার অনুমোদন বাতিল হয়েছে।')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('অনুমোদন বাতিল করা যায়নি: $e')),
      );
    }
  }

  Widget approvedBiodataSection(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('biodata')
          .where('status', isEqualTo: 'approved')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('অনুমোদিত বায়োডাটা লোড করা যায়নি।');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            const Divider(),
            const Text(
              'অনুমোদিত বায়োডাটা',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('এখনো কোনো অনুমোদিত বায়োডাটা নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();
              final name = data['name']?.toString() ?? 'নাম নেই';

              return Card(
                margin: const EdgeInsets.only(top: 8),
                child: ListTile(
                  title: Text(name),
                  subtitle: Text(
                    '${data['gender'] ?? ''} • '
                    '${data['district'] ?? 'জেলা উল্লেখ নেই'}',
                  ),
                  trailing: IconButton(
                    tooltip: 'অনুমোদন বাতিল',
                    color: Colors.red,
                    icon: const Icon(Icons.cancel_outlined),
                    onPressed: () =>
                        revokeBiodataApproval(context, doc.id, name),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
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
                  content: Text('নতুন বায়োডাটা জমা পড়েছে: $name'),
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

  Future<void> rejectPendingBiodata(
    BuildContext context,
    String uid,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('বায়োডাটা বাতিল করুন'),
        content: Text('আপনি কি $name-এর অনুমোদনের আবেদন বাতিল করতে চান?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('ফিরে যান'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('বাতিল করুন'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance.collection('biodata').doc(uid).update({
        'status': 'rejected',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('বায়োডাটার আবেদন বাতিল করা হয়েছে।')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('বাতিল করা যায়নি: $e')),
      );
    }
  }

  // আবেদনকারীর পেমেন্ট যাচাই
  Future<void> verifyPayment(String requestId) async {
    final ref = FirebaseFirestore.instance
        .collection('contact_requests')
        .doc(requestId);

    final doc = await ref.get();
    if (!doc.exists) throw Exception('আবেদনটি পাওয়া যায়নি।');

    final data = doc.data()!;
    final trx = data['paymentTrxId']?.toString().trim().toUpperCase() ?? '';
    final method = (data['paymentMethod'] ?? '').toString();
    final feeValue = data['contactFee'] ?? data['fee'] ?? 0;
    final fee = feeValue is num ? feeValue.toInt() : 0;
    final expectedLength =
        method == 'বিকাশ' || method == 'bKash' ? 10
        : method == 'নগদ' || method == 'Nagad' ? 8
        : 0;

    if (data['paymentStatus'] != 'payment_submitted' ||
        data['status'] == 'cancelled' ||
        data['status'] == 'rejected' ||
        fee <= 0 ||
        expectedLength == 0 ||
        trx.length != expectedLength ||
        !RegExp(r'^[A-Z0-9]+
      'paymentStatus': 'verified',
      'requesterPaymentVerifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (data['status'] == 'payment_submitted') {
      updates['status'] = 'awaiting_recipient';
    }

    await ref.update(updates);
  }

  String _adminDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }
    return 'তথ্য নেই';
  }

  String _adminPaymentStatus(
    dynamic fee,
    dynamic status,
    dynamic trx,
  ) {
    final amount = fee is num ? fee.toInt() : 0;

    if (amount == 0) return 'হাদীয়া প্রয়োজন নেই';
    if (status == 'verified') return 'যাচাই সম্পন্ন';

    if (trx != null && trx.toString().trim().isNotEmpty) {
      return 'যাচাই অপেক্ষমাণ';
    }

    return 'পেমেন্ট জমা হয়নি';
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
                      child: Column(
                        children: [
                          SizedBox(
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
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => rejectPendingBiodata(
                                context,
                                doc.id,
                                data['name']?.toString() ?? 'এই বায়োডাটা',
                              ),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('বায়োডাটা বাতিল করুন'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                              ),
                            ),
                          ),
                        ],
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

  // সব যোগাযোগের আবেদন ও দুই পক্ষের পেমেন্ট ব্যবস্থাপনা
  Widget paymentSection(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('contact_requests')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('যোগাযোগের আবেদন লোড করা যায়নি।');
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
              'যোগাযোগের আবেদন ও পেমেন্ট ব্যবস্থাপনা',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            Text('মোট আবেদন: ${docs.length}'),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('এখনো কোনো যোগাযোগের আবেদন নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();

              final contactFeeValue =
                  data['contactFee'] ?? data['fee'] ?? 0;
              final contactFee = contactFeeValue is num
                  ? contactFeeValue.toInt()
                  : 0;

              final requesterTrx =
                  data['paymentTrxId']?.toString() ?? '';
              final requesterPending = contactFee > 0 &&
                  requesterTrx.trim().isNotEmpty &&
                  data['paymentStatus'] != 'verified';

              final status = data['status']?.toString() ?? 'উল্লেখ নেই';

              return Card(
                margin: const EdgeInsets.only(top: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'আবেদন আইডি: ${doc.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF087B56),
                        ),
                      ),
                      const Divider(),

                      const Text(
                        'আবেদনকারীর তথ্য',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'নাম: ${data['requesterName'] ?? 'উল্লেখ নেই'}',
                      ),
                      Text(
                        'UID: ${data['requesterUid'] ?? 'উল্লেখ নেই'}',
                      ),
                      Text(
  'প্রেরকের পেশা: ${data['requesterProfession'] ?? 'উল্লেখ নেই'}',
),
Text(
  'হাদীয়া নির্ধারণের ক্যাটাগরি: ${data['recipientCategory'] ?? 'উল্লেখ নেই'}',
),
Text('প্রাপকের পেশা অনুযায়ী যোগাযোগের হাদীয়া: $contactFee টাকা'),
                      Text(
                        'পেমেন্ট মাধ্যম: ${data['paymentMethod'] ?? 'নেই'}',
                      ),
                      SelectableText(
                        'TrxID: ${requesterTrx.isEmpty ? 'নেই' : requesterTrx}',
                      ),
                      Text(
                        'পেমেন্ট অবস্থা: ${_adminPaymentStatus(
                          contactFee,
                          data['paymentStatus'],
                          requesterTrx,
                        )}',
                      ),
                      Text(
                        'পেমেন্ট জমার সময়: '
                        '${_adminDate(data['paymentSubmittedAt'])}',
                      ),
                      Text(
                        'যাচাইয়ের সময়: '
                        '${_adminDate(data['requesterPaymentVerifiedAt'])}',
                      ),

                      if (requesterPending) ...[
                        const SizedBox(height: 8),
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
                                        'আবেদনকারীর পেমেন্ট যাচাই সম্পন্ন।',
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
                            label: const Text(
                              'আবেদনকারীর পেমেন্ট যাচাই করুন',
                            ),
                          ),
                        ),
                      ],

                      const Divider(),
                      const Text(
                        'প্রাপকের তথ্য ও সম্মতি',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('নাম: ${data['targetName'] ?? 'উল্লেখ নেই'}'),
                      Text('UID: ${data['targetUid'] ?? 'উল্লেখ নেই'}'),
                      Text(
                        'পেশা: ${data['targetProfession'] ?? 'উল্লেখ নেই'}',
                      ),
                      Text(
                        'সম্মতি: ${data['recipientConsent'] == true ? 'সম্মতি দিয়েছেন' : 'সম্মতি দেননি'}',
                      ),
                      Text(
                        'প্রত্যাখ্যান: ${data['recipientRejected'] == true ? 'হ্যাঁ' : 'না'}',
                      ),
                      Text(
                        'সম্মতির সময়: '
                        '${_adminDate(data['recipientConsentAt'])}',
                      ),
                      Text(
                        'প্রত্যাখ্যানের সময়: '
                        '${_adminDate(data['recipientRejectedAt'])}',
                      ),

                      const Divider(),
                      const Text(
                        'প্রাপকের সম্মতি বিনামূল্যে। শুধু আবেদনকারীর হাদীয়ার পেমেন্ট যাচাই করা হবে।',
                        style: TextStyle(color: Color(0xFF087B56)),
                      ),

                      const Divider(),
                      Text('আবেদনের অবস্থা: $status'),
                      Text(
                        'আবেদনের সময়: ${_adminDate(data['createdAt'])}',
                      ),
                      Text(
                        'সর্বশেষ আপডেট: ${_adminDate(data['updatedAt'])}',
                      ),
                      Text(
                        'বাতিলের সময়: ${_adminDate(data['cancelledAt'])}',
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
          downloadStatsSection(),
          const ContactFeeSettingsSection(),
          biodataSection(context),
          approvedBiodataSection(context),
          paymentSection(context),
          const DirectContactAdminSection(),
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
              ? 'সদস্যের প্রয়োজনীয় তথ্য ও অ্যাকাউন্ট মুছে ফেলার কাজ শেষ হয়েছে কি? '
                  'নিশ্চিত হলে সম্পন্ন করুন।'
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

class ContactFeeSettingsSection extends StatefulWidget {
  const ContactFeeSettingsSection({super.key});

  @override
  State<ContactFeeSettingsSection> createState() =>
      _ContactFeeSettingsSectionState();
}

class _ContactFeeSettingsSectionState
    extends State<ContactFeeSettingsSection> {
  final ContactFeeService _service = ContactFeeService();
  final Map<String, TextEditingController> _mediationControllers = {};
  final Map<String, TextEditingController> _directControllers = {};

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
      final mediationFees = await _service.getContactFees();
      final directFees = await _service.getDirectContactFees();
      if (!mounted) return;

      for (final category in categories) {
        _mediationControllers[category] = TextEditingController(
          text: (mediationFees[category] ?? 0).toString(),
        );
        _directControllers[category] = TextEditingController(
          text: (directFees[category] ?? 0).toString(),
        );
      }
      setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'হাদীয়ার তথ্য লোড করা যায়নি: $e';
      });
    }
  }

  Future<void> saveFees() async {
    final mediationFees = <String, int>{};
    final directFees = <String, int>{};

    for (final category in categories) {
      final mediation = int.tryParse(
        _mediationControllers[category]!.text.trim(),
      );
      final direct = int.tryParse(
        _directControllers[category]!.text.trim(),
      );
      if (mediation == null || mediation < 0 ||
          direct == null || direct < 0) {
        setState(() {
          error = 'প্রতিটি হাদীয়া শূন্য বা তার বেশি পূর্ণসংখ্যায় লিখুন।';
        });
        return;
      }
      mediationFees[category] = mediation;
      directFees[category] = direct;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await _service.updateBothFees(
        contactFees: mediationFees,
        consentFees: const {
          'চাকরিজীবী': 0,
          'ব্যবসায়ী': 0,
          'শিক্ষার্থী': 0,
          'বেকার': 0,
        },
        directContactFee: 0,
        directContactFees: directFees,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('দুই যোগাযোগ মাধ্যমের হাদীয়া সংরক্ষণ হয়েছে।')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'হাদীয়া সংরক্ষণ করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _mediationControllers.values) {
      controller.dispose();
    }
    for (final controller in _directControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget feeInput(
    String category,
    TextEditingController controller,
    String label,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: '$category — $label (টাকা)',
          border: const OutlineInputBorder(),
        ),
      ),
    );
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
              'যোগাযোগ মাধ্যমের হাদীয়া নির্ধারণ',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'শুধু আবেদনকারী হাদীয়া দেবেন। প্রাপকের সম্মতির জন্য কোনো পেমেন্ট নেই। '
              'মধ্যস্থতার ক্ষেত্রে প্রাপকের পেশা এবং সরাসরি যোগাযোগে আবেদনকারীর পেশা অনুযায়ী পরিমাণ নির্ধারিত হবে।',
            ),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (_mediationControllers.isEmpty)
              Text(error ?? 'হাদীয়ার তথ্য পাওয়া যায়নি।')
            else ...[
              const SizedBox(height: 12),
              const Text(
                'মধ্যস্থতাকারীর মাধ্যমে যোগাযোগ — প্রাপকের পেশা অনুযায়ী',
                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF087B56)),
              ),
              for (final category in categories)
                feeInput(category, _mediationControllers[category]!, 'মধ্যস্থতা'),
              const Divider(height: 28),
              const Text(
                'সরাসরি যোগাযোগ — আবেদনকারীর নিজের পেশা অনুযায়ী',
                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF087B56)),
              ),
              for (final category in categories)
                feeInput(category, _directControllers[category]!, 'সরাসরি যোগাযোগ'),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: Colors.red)),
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
                  label: Text(saving ? 'সংরক্ষণ হচ্ছে...' : 'হাদীয়ার তালিকা সংরক্ষণ করুন'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
).hasMatch(trx)) {
      throw Exception('পেমেন্টের তথ্য সঠিক নয় অথবা যাচাইয়ের উপযুক্ত নয়।');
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

  String _adminDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }
    return 'তথ্য নেই';
  }

  String _adminPaymentStatus(
    dynamic fee,
    dynamic status,
    dynamic trx,
  ) {
    final amount = fee is num ? fee.toInt() : 0;

    if (amount == 0) return 'হাদীয়া প্রয়োজন নেই';
    if (status == 'verified') return 'যাচাই সম্পন্ন';

    if (trx != null && trx.toString().trim().isNotEmpty) {
      return 'যাচাই অপেক্ষমাণ';
    }

    return 'পেমেন্ট জমা হয়নি';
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
                      child: Column(
                        children: [
                          SizedBox(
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
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => rejectPendingBiodata(
                                context,
                                doc.id,
                                data['name']?.toString() ?? 'এই বায়োডাটা',
                              ),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('বায়োডাটা বাতিল করুন'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                              ),
                            ),
                          ),
                        ],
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

  // সব যোগাযোগের আবেদন ও দুই পক্ষের পেমেন্ট ব্যবস্থাপনা
  Widget paymentSection(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('contact_requests')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('যোগাযোগের আবেদন লোড করা যায়নি।');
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
              'যোগাযোগের আবেদন ও পেমেন্ট ব্যবস্থাপনা',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            Text('মোট আবেদন: ${docs.length}'),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('এখনো কোনো যোগাযোগের আবেদন নেই।'),
              ),
            ...docs.map((doc) {
              final data = doc.data();

              final contactFeeValue =
                  data['contactFee'] ?? data['fee'] ?? 0;
              final contactFee = contactFeeValue is num
                  ? contactFeeValue.toInt()
                  : 0;

              final requesterTrx =
                  data['paymentTrxId']?.toString() ?? '';
              final requesterPending = contactFee > 0 &&
                  requesterTrx.trim().isNotEmpty &&
                  data['paymentStatus'] != 'verified';

              final status = data['status']?.toString() ?? 'উল্লেখ নেই';

              return Card(
                margin: const EdgeInsets.only(top: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'আবেদন আইডি: ${doc.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF087B56),
                        ),
                      ),
                      const Divider(),

                      const Text(
                        'আবেদনকারীর তথ্য',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'নাম: ${data['requesterName'] ?? 'উল্লেখ নেই'}',
                      ),
                      Text(
                        'UID: ${data['requesterUid'] ?? 'উল্লেখ নেই'}',
                      ),
                      Text(
  'প্রেরকের পেশা: ${data['requesterProfession'] ?? 'উল্লেখ নেই'}',
),
Text(
  'হাদীয়া নির্ধারণের ক্যাটাগরি: ${data['recipientCategory'] ?? 'উল্লেখ নেই'}',
),
Text('প্রাপকের পেশা অনুযায়ী যোগাযোগের হাদীয়া: $contactFee টাকা'),
                      Text(
                        'পেমেন্ট মাধ্যম: ${data['paymentMethod'] ?? 'নেই'}',
                      ),
                      SelectableText(
                        'TrxID: ${requesterTrx.isEmpty ? 'নেই' : requesterTrx}',
                      ),
                      Text(
                        'পেমেন্ট অবস্থা: ${_adminPaymentStatus(
                          contactFee,
                          data['paymentStatus'],
                          requesterTrx,
                        )}',
                      ),
                      Text(
                        'পেমেন্ট জমার সময়: '
                        '${_adminDate(data['paymentSubmittedAt'])}',
                      ),
                      Text(
                        'যাচাইয়ের সময়: '
                        '${_adminDate(data['requesterPaymentVerifiedAt'])}',
                      ),

                      if (requesterPending) ...[
                        const SizedBox(height: 8),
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
                                        'আবেদনকারীর পেমেন্ট যাচাই সম্পন্ন।',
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
                            label: const Text(
                              'আবেদনকারীর পেমেন্ট যাচাই করুন',
                            ),
                          ),
                        ),
                      ],

                      const Divider(),
                      const Text(
                        'প্রাপকের তথ্য ও সম্মতি',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('নাম: ${data['targetName'] ?? 'উল্লেখ নেই'}'),
                      Text('UID: ${data['targetUid'] ?? 'উল্লেখ নেই'}'),
                      Text(
                        'পেশা: ${data['targetProfession'] ?? 'উল্লেখ নেই'}',
                      ),
                      Text(
                        'সম্মতি: ${data['recipientConsent'] == true ? 'সম্মতি দিয়েছেন' : 'সম্মতি দেননি'}',
                      ),
                      Text(
                        'প্রত্যাখ্যান: ${data['recipientRejected'] == true ? 'হ্যাঁ' : 'না'}',
                      ),
                      Text(
                        'সম্মতির সময়: '
                        '${_adminDate(data['recipientConsentAt'])}',
                      ),
                      Text(
                        'প্রত্যাখ্যানের সময়: '
                        '${_adminDate(data['recipientRejectedAt'])}',
                      ),

                      const Divider(),
                      const Text(
                        'প্রাপকের সম্মতি বিনামূল্যে। শুধু আবেদনকারীর হাদীয়ার পেমেন্ট যাচাই করা হবে।',
                        style: TextStyle(color: Color(0xFF087B56)),
                      ),

                      const Divider(),
                      Text('আবেদনের অবস্থা: $status'),
                      Text(
                        'আবেদনের সময়: ${_adminDate(data['createdAt'])}',
                      ),
                      Text(
                        'সর্বশেষ আপডেট: ${_adminDate(data['updatedAt'])}',
                      ),
                      Text(
                        'বাতিলের সময়: ${_adminDate(data['cancelledAt'])}',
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
          downloadStatsSection(),
          const ContactFeeSettingsSection(),
          biodataSection(context),
          approvedBiodataSection(context),
          paymentSection(context),
          const DirectContactAdminSection(),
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
              ? 'সদস্যের প্রয়োজনীয় তথ্য ও অ্যাকাউন্ট মুছে ফেলার কাজ শেষ হয়েছে কি? '
                  'নিশ্চিত হলে সম্পন্ন করুন।'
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

class ContactFeeSettingsSection extends StatefulWidget {
  const ContactFeeSettingsSection({super.key});

  @override
  State<ContactFeeSettingsSection> createState() =>
      _ContactFeeSettingsSectionState();
}

class _ContactFeeSettingsSectionState
    extends State<ContactFeeSettingsSection> {
  final ContactFeeService _service = ContactFeeService();
  final Map<String, TextEditingController> _mediationControllers = {};
  final Map<String, TextEditingController> _directControllers = {};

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
      final mediationFees = await _service.getContactFees();
      final directFees = await _service.getDirectContactFees();
      if (!mounted) return;

      for (final category in categories) {
        _mediationControllers[category] = TextEditingController(
          text: (mediationFees[category] ?? 0).toString(),
        );
        _directControllers[category] = TextEditingController(
          text: (directFees[category] ?? 0).toString(),
        );
      }
      setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'হাদীয়ার তথ্য লোড করা যায়নি: $e';
      });
    }
  }

  Future<void> saveFees() async {
    final mediationFees = <String, int>{};
    final directFees = <String, int>{};

    for (final category in categories) {
      final mediation = int.tryParse(
        _mediationControllers[category]!.text.trim(),
      );
      final direct = int.tryParse(
        _directControllers[category]!.text.trim(),
      );
      if (mediation == null || mediation < 0 ||
          direct == null || direct < 0) {
        setState(() {
          error = 'প্রতিটি হাদীয়া শূন্য বা তার বেশি পূর্ণসংখ্যায় লিখুন।';
        });
        return;
      }
      mediationFees[category] = mediation;
      directFees[category] = direct;
    }

    setState(() {
      saving = true;
      error = null;
    });

    try {
      await _service.updateBothFees(
        contactFees: mediationFees,
        consentFees: const {
          'চাকরিজীবী': 0,
          'ব্যবসায়ী': 0,
          'শিক্ষার্থী': 0,
          'বেকার': 0,
        },
        directContactFee: 0,
        directContactFees: directFees,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('দুই যোগাযোগ মাধ্যমের হাদীয়া সংরক্ষণ হয়েছে।')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'হাদীয়া সংরক্ষণ করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _mediationControllers.values) {
      controller.dispose();
    }
    for (final controller in _directControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget feeInput(
    String category,
    TextEditingController controller,
    String label,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: '$category — $label (টাকা)',
          border: const OutlineInputBorder(),
        ),
      ),
    );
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
              'যোগাযোগ মাধ্যমের হাদীয়া নির্ধারণ',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'শুধু আবেদনকারী হাদীয়া দেবেন। প্রাপকের সম্মতির জন্য কোনো পেমেন্ট নেই। '
              'মধ্যস্থতার ক্ষেত্রে প্রাপকের পেশা এবং সরাসরি যোগাযোগে আবেদনকারীর পেশা অনুযায়ী পরিমাণ নির্ধারিত হবে।',
            ),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (_mediationControllers.isEmpty)
              Text(error ?? 'হাদীয়ার তথ্য পাওয়া যায়নি।')
            else ...[
              const SizedBox(height: 12),
              const Text(
                'মধ্যস্থতাকারীর মাধ্যমে যোগাযোগ — প্রাপকের পেশা অনুযায়ী',
                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF087B56)),
              ),
              for (final category in categories)
                feeInput(category, _mediationControllers[category]!, 'মধ্যস্থতা'),
              const Divider(height: 28),
              const Text(
                'সরাসরি যোগাযোগ — আবেদনকারীর নিজের পেশা অনুযায়ী',
                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF087B56)),
              ),
              for (final category in categories)
                feeInput(category, _directControllers[category]!, 'সরাসরি যোগাযোগ'),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: Colors.red)),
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
                  label: Text(saving ? 'সংরক্ষণ হচ্ছে...' : 'হাদীয়ার তালিকা সংরক্ষণ করুন'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
