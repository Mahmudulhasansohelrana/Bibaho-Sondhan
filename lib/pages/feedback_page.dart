
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const String feedbackAdminUid =
    'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

class FeedbackPage extends StatelessWidget {
  const FeedbackPage({super.key});

  bool get _isAdmin =>
      FirebaseAuth.instance.currentUser?.uid ==
      feedbackAdminUid;

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('প্রথমে লগইন করুন।')),
      );
    }

    return _isAdmin
        ? const _AdminFeedbackList()
        : const _MemberFeedbackPage();
  }
}

class _MemberFeedbackPage extends StatefulWidget {
  const _MemberFeedbackPage();

  @override
  State<_MemberFeedbackPage> createState() =>
      _MemberFeedbackPageState();
}

class _MemberFeedbackPageState
    extends State<_MemberFeedbackPage> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();

  String _category = 'সমস্যা';
  bool _sending = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _sending) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _sending = true);

    try {
      await FirebaseFirestore.instance
          .collection('feedback')
          .add({
        'userId': user.uid,
        'category': _category,
        'message': _messageController.text.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      _messageController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('আপনার বার্তা পাঠানো হয়েছে।'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('পাঠানো যায়নি: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('মতামত ও অভিযোগ'),
        backgroundColor: const Color(0xFF087B56),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'আপনার বার্তা পাঠান',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _category,
                      decoration: const InputDecoration(
                        labelText: 'বার্তার ধরন',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'সমস্যা',
                          child: Text('সমস্যা'),
                        ),
                        DropdownMenuItem(
                          value: 'পরামর্শ',
                          child: Text('পরামর্শ'),
                        ),
                        DropdownMenuItem(
                          value: 'অভিযোগ',
                          child: Text('অভিযোগ'),
                        ),
                        DropdownMenuItem(
                          value: 'অন্যান্য',
                          child: Text('অন্যান্য'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _category = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _messageController,
                      minLines: 4,
                      maxLines: 7,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'আপনার বার্তা লিখুন',
                        hintText: 'বিস্তারিত লিখুন...',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'বার্তা লিখুন।';
                        }
                        if (value.trim().length < 3) {
                          return 'কমপক্ষে ৩টি অক্ষর লিখুন।';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _sending ? null : _submit,
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send),
                        label: const Text('বার্তা পাঠান'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color(0xFF087B56),
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'আপনার পাঠানো বার্তা ও উত্তর',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('feedback')
                .where('userId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('বার্তা লোড করা যায়নি।');
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final docs = snapshot.data!.docs.toList();

              docs.sort((a, b) {
                final aTime = a.data()['createdAt'];
                final bTime = b.data()['createdAt'];

                final aDate = aTime is Timestamp
                    ? aTime.toDate()
                    : DateTime(2000);
                final bDate = bTime is Timestamp
                    ? bTime.toDate()
                    : DateTime(2000);

                return bDate.compareTo(aDate);
              });

              if (docs.isEmpty) {
                return const Text('আপনি এখনো কোনো বার্তা পাঠাননি।');
              }

              return Column(
                children: docs.map((doc) {
                  final data = doc.data();
                  final reply =
                      data['adminReply']?.toString() ?? '';

                  return Card(
                    child: ListTile(
                      title: Text(
                        data['category']?.toString() ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(data['message']?.toString() ?? ''),
                            const SizedBox(height: 8),
                            Text(
                              'অবস্থা: ${_statusText(data['status'])}',
                            ),
                            if (reply.isNotEmpty) ...[
                              const Divider(),
                              const Text(
                                'এডমিনের উত্তর:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(reply),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

String _statusText(dynamic status) {
  switch (status) {
    case 'answered':
      return 'উত্তর দেওয়া হয়েছে';
    case 'reviewing':
      return 'পর্যালোচনা হচ্ছে';
    case 'closed':
      return 'সমাধান হয়েছে';
    default:
      return 'অপেক্ষমাণ';
  }
}

class _AdminFeedbackList extends StatelessWidget {
  const _AdminFeedbackList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('সদস্যদের মতামত ও অভিযোগ'),
        backgroundColor: const Color(0xFF087B56),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('feedback')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('বার্তা লোড করা যায়নি।'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data!.docs.toList();

          docs.sort((a, b) {
            final aTime = a.data()['createdAt'];
            final bTime = b.data()['createdAt'];

            final aDate = aTime is Timestamp
                ? aTime.toDate()
                : DateTime(2000);
            final bDate = bTime is Timestamp
                ? bTime.toDate()
                : DateTime(2000);

            return bDate.compareTo(aDate);
          });

          if (docs.isEmpty) {
            return const Center(
              child: Text('এখনো কোনো বার্তা আসেনি।'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              return _AdminFeedbackCard(
                doc: docs[index],
              );
            },
          );
        },
      ),
    );
  }
}

class _AdminFeedbackCard extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  const _AdminFeedbackCard({required this.doc});

  @override
  State<_AdminFeedbackCard> createState() =>
      _AdminFeedbackCardState();
}

class _AdminFeedbackCardState
    extends State<_AdminFeedbackCard> {
  late final TextEditingController _replyController;
  String _status = 'pending';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final data = widget.doc.data();
    _replyController = TextEditingController(
      text: data['adminReply']?.toString() ?? '',
    );
    _status = data['status']?.toString() ?? 'pending';
  }

  Future<void> _saveReply() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await widget.doc.reference.update({
        'adminReply': _replyController.text.trim(),
        'status': _status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('উত্তর সংরক্ষণ হয়েছে।')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সংরক্ষণ হয়নি: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.doc.data();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['category']?.toString() ?? 'অন্যান্য',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(data['message']?.toString() ?? ''),
            const SizedBox(height: 8),
            Text(
              'সদস্য UID: ${data['userId'] ?? ''}',
              style: const TextStyle(fontSize: 11),
            ),
            const Divider(),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(
                labelText: 'বার্তার অবস্থা',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('অপেক্ষমাণ'),
                ),
                DropdownMenuItem(
                  value: 'reviewing',
                  child: Text('পর্যালোচনা হচ্ছে'),
                ),
                DropdownMenuItem(
                  value: 'answered',
                  child: Text('উত্তর দেওয়া হয়েছে'),
                ),
                DropdownMenuItem(
                  value: 'closed',
                  child: Text('সমাধান হয়েছে'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _replyController,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'এডমিনের উত্তর',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _saveReply,
                icon: const Icon(Icons.save),
                label: Text(
                  _saving ? 'সংরক্ষণ হচ্ছে...' : 'উত্তর সংরক্ষণ করুন',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF087B56),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
