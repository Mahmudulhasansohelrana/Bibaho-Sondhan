import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/contact_chat_service.dart';

class ContactChatPage extends StatefulWidget {
  final String chatId;
  final String type; // direct অথবা mediation

  const ContactChatPage({
    super.key,
    required this.chatId,
    required this.type,
  });

  @override
  State<ContactChatPage> createState() => _ContactChatPageState();
}

class _ContactChatPageState extends State<ContactChatPage> {
  final ContactChatService _service = ContactChatService();
  final TextEditingController _controller = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _sending = false;
  bool _blocked = false;
  bool _checkingBlock = true;

  bool get _isDirect => widget.type == 'direct';

  @override
  void initState() {
    super.initState();
    _refreshBlockStatus();
  }

  Future<void> _refreshBlockStatus() async {
    if (!_isDirect) {
      if (mounted) setState(() { _blocked = false; _checkingBlock = false; });
      return;
    }
    try {
      final blocked = await _service.isParticipantBlocked(type: widget.type, chatId: widget.chatId);
      if (mounted) setState(() { _blocked = blocked; _checkingBlock = false; });
    } catch (_) {
      if (mounted) setState(() => _checkingBlock = false);
    }
  }

  Future<void> _handleChatAction(String action) async {
    if (action == 'block') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('সদস্যকে ব্লক করবেন?'),
          content: const Text('ব্লক করলে আপনাদের মধ্যে নতুন মেসেজ ও ছবি আদান-প্রদান বন্ধ থাকবে। পরে ব্লক তালিকা থেকে আনব্লক করা যাবে।'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('না')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('ব্লক করুন')),
          ],
        ),
      );
      if (confirmed != true) return;
      try {
        final otherUid = await _service.otherParticipantUid(type: widget.type, chatId: widget.chatId);
        await _service.blockParticipant(otherUid: otherUid);
        if (!mounted) return;
        setState(() => _blocked = true);
        _showError('সদস্যকে ব্লক করা হয়েছে।');
      } catch (e) {
        _showError('ব্লক করা যায়নি: $e');
      }
    } else if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('নিজের চ্যাট মুছে ফেলবেন?'),
          content: const Text('কথোপকথনটি শুধু আপনার চ্যাট থেকে আড়াল হবে। অন্য সদস্যের চ্যাট বা বার্তা মুছে যাবে না।'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('বাতিল')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('আমার চ্যাট মুছুন')),
          ],
        ),
      );
      if (confirmed != true) return;
      try {
        await _service.deleteConversationForMe(type: widget.type, chatId: widget.chatId);
        if (!mounted) return;
        setState(() {});
        _showError('আপনার চ্যাট থেকে পুরোনো কথোপকথন মুছে দেওয়া হয়েছে।');
      } catch (e) {
        _showError('চ্যাট মুছতে সমস্যা হয়েছে: $e');
      }
    }
  }

  Future<void> _sendText() async {
    if (_sending) return;
    final value = _controller.text.trim();
    if (value.isEmpty) return;

    setState(() => _sending = true);
    try {
      await _service.sendText(
        type: widget.type,
        chatId: widget.chatId,
        text: value,
      );
      _controller.clear();
    } catch (e) {
      _showError('মেসেজ পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_sending) return;
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (image == null) return;

      setState(() => _sending = true);
      await _service.sendImage(
        type: widget.type,
        chatId: widget.chatId,
        image: image,
      );
    } catch (e) {
      _showError('ছবি পাঠানো যায়নি: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showImageOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('গ্যালারি থেকে ছবি'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('ক্যামেরায় ছবি তুলুন'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _time(dynamic value) {
    if (value is! Timestamp) return '';
    final date = value.toDate().toLocal();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    return '$hour:${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _imageMessage(String path) {
    return FutureBuilder<Uint8List?>(
      future: _service.loadImage(path),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('ছবিটি দেখার অনুমতি নেই বা লোড হয়নি।');
        }
        if (!snapshot.hasData) {
          return const SizedBox(
            width: 180,
            height: 140,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null) return const Text('ছবিটি পাওয়া যায়নি।');
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            bytes,
            width: 220,
            fit: BoxFit.cover,
          ),
        );
      },
    );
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
        title: Text(_isDirect ? 'সরাসরি যোগাযোগ' : 'অ্যাডমিনের মধ্যস্থতায় চ্যাট'),
        actions: [
          if (_isDirect)
            PopupMenuButton<String>(
              onSelected: _handleChatAction,
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'block',
                  enabled: !_blocked,
                  child: Row(children: [
                    const Icon(Icons.block, color: Colors.red),
                    const SizedBox(width: 8),
                    Text(_blocked ? 'ইতোমধ্যে ব্লক করা' : 'সদস্যকে ব্লক করুন'),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete_outline),
                    SizedBox(width: 8),
                    Text('নিজের চ্যাট মুছুন'),
                  ]),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            color: _isDirect
                ? const Color(0xFFE5F3EC)
                : const Color(0xFFFFF4D8),
            child: Text(
              _isDirect
                  ? 'ব্যক্তিগত কথোপকথন: শুধু এই দুই সদস্য মেসেজ ও ছবি দেখতে পারবেন। অ্যাডমিনও দেখতে পারবেন না।'
                  : 'মধ্যস্থতাধীন কথোপকথন: দুই সদস্য ও অ্যাডমিন মেসেজ ও ছবি দেখতে পারবেন।',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _service.watchMessages(
                type: widget.type,
                chatId: widget.chatId,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('চ্যাট লোড করা যায়নি। নিরাপত্তা অনুমতি পরীক্ষা করুন।'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!.docs;
                if (messages.isEmpty) {
                  return const Center(child: Text('আসসালামু আলাইকুম। কথোপকথন শুরু করুন।'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();
                    final mine = data['senderUid'] ==
                        FirebaseAuth.instance.currentUser?.uid;
                    final isImage = data['type'] == 'image';
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.all(10),
                        constraints: const BoxConstraints(maxWidth: 260),
                        decoration: BoxDecoration(
                          color: mine ? const Color(0xFFDDF3E7) : Colors.white,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: const Color(0xFFE4EAE6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (isImage)
                              _imageMessage(data['storagePath']?.toString() ?? '')
                            else
                              Text(data['text']?.toString() ?? ''),
                            const SizedBox(height: 4),
                            Text(
                              _time(data['createdAt']),
                              style: const TextStyle(fontSize: 10, color: Colors.black54),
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
          if (_isDirect && _blocked)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: const Color(0xFFFFE8E8),
              child: const Text(
                'আপনাদের একজন অন্যজনকে ব্লক করেছেন। নতুন মেসেজ ও ছবি পাঠানো বন্ধ।',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
              ),
            ),
          if (_checkingBlock && _isDirect)
            const LinearProgressIndicator(minHeight: 2),
          if (_sending) const LinearProgressIndicator(minHeight: 2),
          if (!_blocked)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'ছবি পাঠান',
                    onPressed: _sending ? null : _showImageOptions,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        hintText: 'মেসেজ লিখুন...',
                        counterText: '',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _sending ? null : _sendText,
                    icon: const Icon(Icons.send, color: Color(0xFF087B56)),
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
