import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ContactRequestsPage extends StatelessWidget {
  const ContactRequestsPage({super.key});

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
        'status': 'recipient_consented',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('যোগাযোগের সম্মতি দেওয়া হয়েছে।'),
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
        title: const Text('যোগাযোগের অনুরোধ'),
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

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final requests = snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return const Center(
              child: Text('আপনার কাছে এখনো কোনো যোগাযোগের অনুরোধ আসেনি।'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final doc = requests[index];
              final data = doc.data();
              final paymentVerified =
                  data['paymentStatus'] == 'verified';
              final consentGiven =
                  data['recipientConsent'] == true;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'যোগাযোগের অনুরোধ',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('নির্ধারিত ফি: ${data['fee'] ?? 0} টাকা'),
                      Text(
                        paymentVerified
                            ? 'পেমেন্ট: অ্যাডমিন যাচাই করেছেন'
                            : 'পেমেন্ট: যাচাইয়ের অপেক্ষায়',
                      ),
                      Text(
                        consentGiven
                            ? 'আপনি যোগাযোগে সম্মতি দিয়েছেন'
                            : 'আপনার সম্মতির অপেক্ষায়',
                      ),
                      const SizedBox(height: 12),
                      if (paymentVerified && !consentGiven)
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () =>
                                _giveConsent(context, doc.id),
                            icon: const Icon(Icons.check_circle),
                            label: const Text('যোগাযোগে সম্মতি দিন'),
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
