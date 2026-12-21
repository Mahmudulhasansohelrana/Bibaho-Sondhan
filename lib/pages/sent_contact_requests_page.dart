import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SentContactRequestsPage extends StatelessWidget {
  const SentContactRequestsPage({super.key});

  String statusText(Map<String, dynamic> data) {
    if (data['paymentStatus'] == 'pending') {
      return 'পেমেন্ট যাচাই অপেক্ষমাণ';
    }
    if (data['paymentStatus'] == 'verified' &&
        data['recipientConsent'] == false) {
      return 'প্রাপক সম্মতির অপেক্ষায়';
    }
    if (data['recipientConsent'] == true) {
      return 'প্রাপক সম্মতি দিয়েছেন';
    }
    return 'অনুরোধ পাঠানো হয়েছে';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('আমার পাঠানো অনুরোধ')),
        body: const Center(child: Text('প্রথমে লগইন করুন।')),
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
              child: Text('আপনি এখনো কোনো যোগাযোগের অনুরোধ পাঠাননি।'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final data = requests[index].data();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person),
                  ),
                  title: Text(
                    data['targetName']?.toString() ?? 'নাম পাওয়া যায়নি',
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),
                      Text('যোগাযোগ ফি: ${data['fee'] ?? 0} টাকা'),
                      const SizedBox(height: 4),
                      Text('অবস্থা: ${statusText(data)}'),
                    ],
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
