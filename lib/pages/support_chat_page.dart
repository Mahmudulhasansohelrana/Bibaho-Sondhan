
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const String supportAdminUid =
    'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

class SupportChatPage extends StatelessWidget {
  final String? chatUid;

  const SupportChatPage({super.key, this.chatUid});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('প্রথমে লগইন করুন।')),
      );
    }

    final isAdmin = user.uid == supportAdminUid;

    if (isAdmin && chatUid == null) {
      return const _AdminChatInbox();
    }

    final targetUid = isAdmin ? chatUid : user.uid;

    if (targetUid == null ||
        (!isAdmin && targetUid != user.uid)) {
      return const Scaffold(
        body: Center(child: Text('চ্যাট খোলা যাচ্ছে না।')),
      );
    }

    return _ChatConversation(
      chatUid: targetUid,
      isAdmin: isAdmin,
    );
  }
}

class _AdminChatInbox extends StatelessWidget {
  const _AdminChatInbox();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('সদস্যদের মেসেজ'),
        backgroundColor: const Color(0xFF087B56),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('support_chats')
            .orderBy('updatedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('মেসেজ লোড করা যায়নি।'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final chats = snapshot.data!.docs;

          if (chats.isEmpty) {
            return const Center(
              child: Text('এখনো কোনো মেসেজ আসেনি।'),
            );
          }

          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1),
            itemBuilder: (context, index) {
              final doc = chats[index];
              final data = doc.data();

              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF087B56),
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                title: Text(
                  data['userName']?.toString() ?? 'সদস্য',
                ),
                subtitle: Text(
                  data['lastMessage']?.toString() ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SupportChatPage(
                        chatUid: doc.id,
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

class _ChatConversation extends StatefulWidget {
  final String chatUid;
  final bool isAdmin;

  const _ChatConversation({
    required this.chatUid,
    required this.isAdmin,
  });

  @override
  State<_ChatConversation> createState() =>
      _ChatConversationState();
}

class _ChatConversationState
    extends State<_ChatConversation> {
  final TextEditingController _controller =
      TextEditingController();

  bool _sending = false;

  CollectionReference<Map<String, dynamic>> get _messages =>
      FirebaseFirestore.instance
          .collection('support_chats')
          .doc(widget.chatUid)
          .collection('messages');

  Future<void> _sendMessage() async {
    final message = _controller.text.trim();
    final user = FirebaseAuth.instance.currentUser;

    if (message.isEmpty || user == null || _sending) {
      return;
    }

    if (message.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('মেসেজ ২০০০ অক্ষরের মধ্যে লিখুন।'),
        ),
      );
      return;
    }

    setState(() => _sending = true);

    try {
      final db = FirebaseFirestore.instance;
      final chatRef =
          db.collection('support_chats').doc(widget.chatUid);

      final chatSnapshot = await chatRef.get();

      final userName = widget.isAdmin
          ? (chatSnapshot.data()?['userName']?.toString() ??
              'সদস্য')
          : (user.email ?? 'সদস্য');

      final role = widget.isAdmin ? 'admin' : 'user';

      final batch = db.batch();

      batch.set(_messages.doc(), {
        'senderUid': user.uid,
        'senderRole': role,
        'text': message,
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.set(
        chatRef,
        {
          'userId': widget.chatUid,
          'userName': userName,
          'lastMessage': message,
          'lastSenderUid': user.uid,
          'lastSenderRole': role,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      _controller.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('মেসেজ পাঠানো যায়নি: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  String _formatTime(dynamic value) {
    if (value is! Timestamp) return '';

    final date = value.toDate().toLocal();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isAdmin
              ? 'সদস্যের সাথে চ্যাট'
              : 'এডমিনের সাথে চ্যাট',
        ),
        backgroundColor: const Color(0xFF087B56),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _messages.orderBy('createdAt').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('মেসেজ লোড করা যায়নি।'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final messages = snapshot.data!.docs;

                if (messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'আসসালামু আলাইকুম। আপনার মেসেজ লিখুন।',
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();
                    final mine = data['senderUid'] ==
                        FirebaseAuth.instance.currentUser?.uid;

                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth:
                              MediaQuery.of(context).size.width *
                                  0.78,
                        ),
                        margin: const EdgeInsets.symmetric(
                          vertical: 5,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mine
                              ? const Color(0xFFDCF5E8)
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.end,
                          children: [
                            Text(
                              data['text']?.toString() ?? '',
                              style: const TextStyle(fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatTime(data['createdAt']),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade600,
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
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        hintText: 'আপনার মেসেজ লিখুন...',
                        counterText: '',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _sending ? null : _sendMessage,
                    icon: _sending
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.send,
                            color: Color(0xFF087B56),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
