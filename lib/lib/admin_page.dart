
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  Future<void> approveBiodata(
    String uid,
  ) async {
    await FirebaseFirestore.instance
        .collection('biodata')
        .doc(uid)
        .update({
      'status': 'approved',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null ||
        user.uid != 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2') {
      return const Scaffold(
        body: Center(
          child: Text('আপনার অ্যাডমিন অনুমতি নেই।'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('অ্যাডমিন প্যানেল'),
        backgroundColor: const Color(0xFF087B56),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('biodata')
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('তথ্য লোড করা যায়নি।'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return const Center(
              child: Text('অনুমোদনের অপেক্ষায় কোনো বায়োডাটা নেই।'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: documents.length,
            itemBuilder: (context, index) {
              final doc = documents[index];
              final data = doc.data();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? 'নাম নেই',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('বয়স: ${data['age'] ?? ''}'),
                      Text('লিঙ্গ: ${data['gender'] ?? ''}'),
                      Text('জেলা: ${data['district'] ?? ''}'),
                      Text('উপজেলা: ${data['upazila'] ?? ''}'),
                      Text('শিক্ষা: ${data['education'] ?? ''}'),
                      Text('পেশা: ${data['profession'] ?? ''}'),
                      Text('বৈবাহিক অবস্থা: ${data['maritalStatus'] ?? ''}'),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            try {
                              await approveBiodata(doc.id);

                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'বায়োডাটা অনুমোদন হয়েছে।',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'অনুমোদন করা যায়নি: $e',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.check_circle),
                          label: const Text('অনুমোদন করুন'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF087B56),
                            foregroundColor: Colors.white,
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
