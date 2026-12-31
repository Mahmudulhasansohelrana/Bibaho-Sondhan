import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/notification_service.dart';

class NotificationInboxPage extends StatelessWidget {
  const NotificationInboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('নোটিফিকেশন')),
      body: uid == null
          ? const Center(child: Text('নোটিফিকেশন দেখতে লগইন করুন।'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('notifications')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('নোটিফিকেশন লোড করা যায়নি। পরে আবার চেষ্টা করুন।'),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('এখনো কোনো নোটিফিকেশন নেই।'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final isRead = data['isRead'] == true;
                    final title = (data['title'] ?? 'নোটিফিকেশন').toString();
                    final body = (data['body'] ?? '').toString();
                    return Card(
                      margin: EdgeInsets.zero,
                      color: isRead ? Colors.white : const Color(0xFFE8F5E9),
                      child: ListTile(
                        leading: Icon(
                          isRead
                              ? Icons.notifications_none
                              : Icons.notifications_active,
                          color: isRead ? Colors.grey : Colors.red,
                        ),
                        title: Text(
                          title,
                          style: TextStyle(
                            fontWeight:
                                isRead ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(body),
                        trailing: isRead
                            ? const Icon(Icons.check, color: Colors.grey)
                            : const Icon(Icons.circle, color: Colors.red, size: 10),
                        onTap: isRead
                            ? null
                            : () async {
                                try {
                                  await doc.reference.update({
                                    'isRead': true,
                                    'readAt': FieldValue.serverTimestamp(),
                                  });
                                } catch (_) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'নোটিফিকেশন পড়া হিসেবে চিহ্নিত করা যায়নি।',
                                      ),
                                    ),
                                  );
                                }
                              },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
