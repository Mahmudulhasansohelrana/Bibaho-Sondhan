import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  static const String adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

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
                child: ListTile(
                  title: Text(data['name']?.toString() ?? 'নাম নেই'),
                  subtitle: Text(
                    'বয়স: ${data['age'] ?? ''}\n'
                    'জেলা: ${data['district'] ?? ''}\n'
                    'পেশা: ${data['profession'] ?? ''}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    onPressed: () async {
                      try {
                        await approveBiodata(doc.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('বায়োডাটা অনুমোদিত হয়েছে।')),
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
                  ),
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
                      SelectableText('TrxID: ${data['paymentTrxId'] ?? ''}'),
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
                                    content: Text('পেমেন্ট যাচাই করে অনুমোদন করা হয়েছে।'),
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
                                    content: Text('রিপোর্ট পর্যালোচনা সম্পন্ন হয়েছে।'),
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
  biodataSection(context),
  paymentSection(context),
  reportSection(context),
],
      ),
    );
  }
}
