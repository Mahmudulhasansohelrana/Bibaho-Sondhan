import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/contact_request_service.dart';
import '../services/direct_contact_service.dart';

class PaymentMenuPage extends StatefulWidget {
  const PaymentMenuPage({super.key});

  static const String mediation = 'mediation';
  static const String direct = 'direct';
  static const String paymentNumber = '01751496505';

  static final ValueNotifier<PaymentRequestSelection?> selectedRequest =
      ValueNotifier<PaymentRequestSelection?>(null);

  static void openRequest(
    BuildContext context, {
    required String requestId,
    required String requestType,
  }) {
    selectedRequest.value = PaymentRequestSelection(
      requestId: requestId,
      requestType: requestType,
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  State<PaymentMenuPage> createState() => _PaymentMenuPageState();
}

class PaymentRequestSelection {
  final String requestId;
  final String requestType;

  const PaymentRequestSelection({
    required this.requestId,
    required this.requestType,
  });
}

class _PaymentMenuPageState extends State<PaymentMenuPage> {
  String _method = 'বিকাশ';
  final TextEditingController _trxController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _trxController.dispose();
    super.dispose();
  }

  CollectionReference<Map<String, dynamic>> _collection(String type) {
    return FirebaseFirestore.instance.collection(
      type == PaymentMenuPage.direct
          ? 'direct_contact_requests'
          : 'contact_requests',
    );
  }

  String _category(Map<String, dynamic> data, String type) {
    if (type == PaymentMenuPage.direct) {
      return (data['targetCategory'] ?? data['targetProfession'] ?? 'উল্লেখ নেই').toString();
    }
    return (data['profession'] ?? 'উল্লেখ নেই').toString();
  }

  String _categoryTitle(String category, String type) {
    if (type == PaymentMenuPage.direct) {
      return 'প্রাপকের পেশা: $category';
    }
    return 'প্রাপকের পেশা: $category';
  }

  Future<void> _submit(
    PaymentRequestSelection selection,
    Map<String, dynamic> data,
  ) async {
    if (_submitting) return;
    final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
    if (fee <= 0) return;
    final trx = _trxController.text.trim().toUpperCase();
    final expectedLength = _method == 'বিকাশ' ? 10 : _method == 'নগদ' ? 8 : 0;
    if (expectedLength == 0 || trx.length != expectedLength ||
        !RegExp(r'^[A-Z0-9]+

    setState(() => _submitting = true);
    try {
      if (selection.requestType == PaymentMenuPage.direct) {
        await DirectContactService().submitPayment(
          requestId: selection.requestId,
          method: _method,
          trxId: _trxController.text.trim(),
        );
      } else {
        await ContactRequestService().submitPayment(
          requestId: selection.requestId,
          method: _method,
          trxId: _trxController.text.trim(),
        );
      }
      _trxController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('পেমেন্ট তথ্য জমা হয়েছে। অ্যাডমিন যাচাই করবেন।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('পেমেন্ট জমা দেওয়া যায়নি: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _paymentDetails(
    PaymentRequestSelection selection,
    Map<String, dynamic> data,
  ) {
    final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
    final status = (data['paymentStatus'] ?? 'pending').toString();
    final category = _category(data, selection.requestType);
    final name = (data['targetName'] ?? '').toString();
    final cancelled = data['status'] == 'cancelled' ||
        data['status'] == 'rejected';
    final alreadySubmitted = status == 'payment_submitted' ||
        status == 'verified' ||
        (data['paymentTrxId'] ?? '').toString().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  selection.requestType == PaymentMenuPage.direct
                      ? 'সরাসরি যোগাযোগের হাদীয়া'
                      : 'মধ্যস্থতাকারীর মাধ্যমে যোগাযোগের হাদীয়া',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (name.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('যার বায়োডাটায় আবেদন: $name'),
                ],
                const SizedBox(height: 8),
                Text(_categoryTitle(category, selection.requestType)),
                const SizedBox(height: 14),
                Text(
                  '$fee টাকা',
                  style: const TextStyle(
                    fontSize: 28,
                    color: Color(0xFF087B56),
                    fontWeight: FontWeight.w900,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'হাদীয়ার একটি অংশ দরিদ্র ও অসহায় মানুষের কল্যাণে ব্যয় করা হবে, ইনশাআল্লাহ।',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (fee == 0)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'এই ক্যাটাগরির হাদীয়া ০ টাকা। কোনো পেমেন্ট বা TrxID প্রয়োজন নেই। আবেদনটি পরবর্তী ধাপে রয়েছে।',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else if (cancelled)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('এই আবেদনটি বাতিল বা প্রত্যাখ্যাত হয়েছে।'),
            ),
          )
        else if (status == 'verified')
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'আপনার পেমেন্ট অ্যাডমিন যাচাই করেছেন।',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else if (alreadySubmitted)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'পেমেন্ট তথ্য জমা হয়েছে। অ্যাডমিন যাচাইয়ের অপেক্ষায় আছে।',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else ...[
          DropdownButtonFormField<String>(
            value: _method,
            decoration: const InputDecoration(labelText: 'পেমেন্ট মাধ্যম'),
            items: const [
              DropdownMenuItem(value: 'বিকাশ', child: Text('বিকাশ')),
              DropdownMenuItem(value: 'নগদ', child: Text('নগদ')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _method = value);
            },
          ),
          const SizedBox(height: 14),
          Text(
            '$_method নম্বরে $fee টাকা Send Money করুন',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SelectableText(
                PaymentMenuPage.paymentNumber,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(
                    const ClipboardData(text: PaymentMenuPage.paymentNumber),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('পেমেন্ট নম্বর কপি হয়েছে।')),
                  );
                },
                icon: const Icon(Icons.copy),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _trxController,
            textCapitalization: TextCapitalization.characters,
            keyboardType: TextInputType.text,
            maxLength: _method == 'বিকাশ' ? 10 : 8,
            decoration: InputDecoration(
              labelText: 'পেমেন্টের TrxID',
              hintText: _method == 'বিকাশ' ? 'যেমন: BAH689196S' : 'নগদের TrxID লিখুন',
              helperText: _method == 'বিকাশ'
                  ? 'বিকাশ TrxID: ১০টি ইংরেজি অক্ষর/সংখ্যা'
                  : 'নগদ TrxID: ৮টি ইংরেজি অক্ষর/সংখ্যা',
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _submitting
                ? null
                : () => _submit(selection, data),
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: const Text('পেমেন্ট তথ্য জমা দিন'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('পেমেন্ট')),
        body: const Center(child: Text('পেমেন্ট করতে প্রথমে লগইন করুন।')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('পেমেন্ট মেনু')),
      body: ValueListenableBuilder<PaymentRequestSelection?>(
        valueListenable: PaymentMenuPage.selectedRequest,
        builder: (context, selection, _) {
          if (selection == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'বায়োডাটার যোগাযোগ অপশন থেকে আবেদন করলে সংশ্লিষ্ট হাদীয়ার পরিমাণসহ এখানে পেমেন্টের তথ্য দেখাবে।',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _collection(selection.requestType)
                .doc(selection.requestId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('পেমেন্টের তথ্য লোড করা যায়নি।'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final doc = snapshot.data!;
              if (!doc.exists) {
                return const Center(child: Text('যোগাযোগের আবেদন পাওয়া যায়নি।'));
              }
              final data = doc.data()!;
              if (data['requesterUid'] != user.uid) {
                return const Center(
                  child: Text('শুধু আবেদনকারী এই পেমেন্ট দেখতে পারবেন।'),
                );
              }
              return _paymentDetails(selection, data);
            },
          );
        },
      ),
    );
  }
}
).hasMatch(trx)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_method == 'বিকাশ'
            ? 'সঠিক ১০ অক্ষরের বিকাশ TrxID দিন।'
            : _method == 'নগদ'
                ? 'সঠিক ৮ অক্ষরের নগদ TrxID দিন।'
                : 'সঠিক পেমেন্ট মাধ্যম নির্বাচন করুন।')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      if (selection.requestType == PaymentMenuPage.direct) {
        await DirectContactService().submitPayment(
          requestId: selection.requestId,
          method: _method,
          trxId: _trxController.text.trim(),
        );
      } else {
        await ContactRequestService().submitPayment(
          requestId: selection.requestId,
          method: _method,
          trxId: _trxController.text.trim(),
        );
      }
      _trxController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('পেমেন্ট তথ্য জমা হয়েছে। অ্যাডমিন যাচাই করবেন।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('পেমেন্ট জমা দেওয়া যায়নি: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _paymentDetails(
    PaymentRequestSelection selection,
    Map<String, dynamic> data,
  ) {
    final fee = data['fee'] is num ? (data['fee'] as num).toInt() : 0;
    final status = (data['paymentStatus'] ?? 'pending').toString();
    final category = _category(data, selection.requestType);
    final name = (data['targetName'] ?? '').toString();
    final cancelled = data['status'] == 'cancelled' ||
        data['status'] == 'rejected';
    final alreadySubmitted = status == 'payment_submitted' ||
        status == 'verified' ||
        (data['paymentTrxId'] ?? '').toString().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  selection.requestType == PaymentMenuPage.direct
                      ? 'সরাসরি যোগাযোগের হাদীয়া'
                      : 'মধ্যস্থতাকারীর মাধ্যমে যোগাযোগের হাদীয়া',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (name.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('যার বায়োডাটায় আবেদন: $name'),
                ],
                const SizedBox(height: 8),
                Text(_categoryTitle(category, selection.requestType)),
                const SizedBox(height: 14),
                Text(
                  '$fee টাকা',
                  style: const TextStyle(
                    fontSize: 28,
                    color: Color(0xFF087B56),
                    fontWeight: FontWeight.w900,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'হাদীয়ার একটি অংশ দরিদ্র ও অসহায় মানুষের কল্যাণে ব্যয় করা হবে, ইনশাআল্লাহ।',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (fee == 0)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'এই ক্যাটাগরির হাদীয়া ০ টাকা। কোনো পেমেন্ট বা TrxID প্রয়োজন নেই। আবেদনটি পরবর্তী ধাপে রয়েছে।',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else if (cancelled)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('এই আবেদনটি বাতিল বা প্রত্যাখ্যাত হয়েছে।'),
            ),
          )
        else if (status == 'verified')
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'আপনার পেমেন্ট অ্যাডমিন যাচাই করেছেন।',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else if (alreadySubmitted)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'পেমেন্ট তথ্য জমা হয়েছে। অ্যাডমিন যাচাইয়ের অপেক্ষায় আছে।',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else ...[
          DropdownButtonFormField<String>(
            value: _method,
            decoration: const InputDecoration(labelText: 'পেমেন্ট মাধ্যম'),
            items: const [
              DropdownMenuItem(value: 'বিকাশ', child: Text('বিকাশ')),
              DropdownMenuItem(value: 'নগদ', child: Text('নগদ')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _method = value);
            },
          ),
          const SizedBox(height: 14),
          Text(
            '$_method নম্বরে $fee টাকা Send Money করুন',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SelectableText(
                PaymentMenuPage.paymentNumber,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(
                    const ClipboardData(text: PaymentMenuPage.paymentNumber),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('পেমেন্ট নম্বর কপি হয়েছে।')),
                  );
                },
                icon: const Icon(Icons.copy),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _trxController,
            decoration: const InputDecoration(
              labelText: 'পেমেন্টের TrxID',
              hintText: 'টাকা পাঠানোর পর TrxID লিখুন',
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _submitting
                ? null
                : () => _submit(selection, data),
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: const Text('পেমেন্ট তথ্য জমা দিন'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('পেমেন্ট')),
        body: const Center(child: Text('পেমেন্ট করতে প্রথমে লগইন করুন।')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('পেমেন্ট মেনু')),
      body: ValueListenableBuilder<PaymentRequestSelection?>(
        valueListenable: PaymentMenuPage.selectedRequest,
        builder: (context, selection, _) {
          if (selection == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'বায়োডাটার যোগাযোগ অপশন থেকে আবেদন করলে সংশ্লিষ্ট হাদীয়ার পরিমাণসহ এখানে পেমেন্টের তথ্য দেখাবে।',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _collection(selection.requestType)
                .doc(selection.requestId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('পেমেন্টের তথ্য লোড করা যায়নি।'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final doc = snapshot.data!;
              if (!doc.exists) {
                return const Center(child: Text('যোগাযোগের আবেদন পাওয়া যায়নি।'));
              }
              final data = doc.data()!;
              if (data['requesterUid'] != user.uid) {
                return const Center(
                  child: Text('শুধু আবেদনকারী এই পেমেন্ট দেখতে পারবেন।'),
                );
              }
              return _paymentDetails(selection, data);
            },
          );
        },
      ),
    );
  }
}
