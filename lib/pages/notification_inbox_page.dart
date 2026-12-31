import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const String _adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

class NotificationInboxPage extends StatefulWidget {
  const NotificationInboxPage({super.key});

  @override
  State<NotificationInboxPage> createState() => _NotificationInboxPageState();
}

class _NotificationInboxPageState extends State<NotificationInboxPage> {
  bool _sendingAnnouncement = false;

  Future<void> _sendAnnouncement() async {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('সবার জন্য ঘোষণা'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'শিরোনাম'),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'শিরোনাম লিখুন'
                        : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: bodyController,
                maxLength: 1000,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'বিস্তারিত'),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'ঘোষণার বিস্তারিত লিখুন'
                        : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) return;
              Navigator.pop(dialogContext, {
                'title': titleController.text.trim(),
                'body': bodyController.text.trim(),
              });
            },
            child: const Text('পাঠান'),
          ),
        ],
      ),
    );
    titleController.dispose();
    bodyController.dispose();
    if (values == null || !mounted) return;

    setState(() => _sendingAnnouncement = true);
    try {
      final members =
          await FirebaseFirestore.instance.collection('biodata').get();
      var sent = 0;
      for (var start = 0; start < members.docs.length; start += 450) {
        final batch = FirebaseFirestore.instance.batch();
        final end = (start + 450 < members.docs.length)
            ? start + 450
            : members.docs.length;
        for (final member in members.docs.sublist(start, end)) {
          final notificationRef = FirebaseFirestore.instance
              .collection('users')
              .doc(member.id)
              .collection('notifications')
              .doc();
          batch.set(notificationRef, {
            'title': values['title'],
            'body': values['body'],
            'type': 'announcement',
            'createdAt': FieldValue.serverTimestamp(),
            'isRead': false,
          });
        }
        await batch.commit();
        sent += end - start;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$sent জন সদস্যকে ঘোষণা পাঠানো হয়েছে।')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ঘোষণা পাঠানো যায়নি: $e')),
      );
    } finally {
      if (mounted) setState(() => _sendingAnnouncement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final isAdmin = uid == _adminUid;
    return Scaffold(
      appBar: AppBar(title: const Text('নোটিফিকেশন')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _sendingAnnouncement ? null : _sendAnnouncement,
              icon: _sendingAnnouncement
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.campaign),
              label: Text(
                _sendingAnnouncement ? 'পাঠানো হচ্ছে' : 'সবার জন্য ঘোষণা',
              ),
            )
          : null,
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
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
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
