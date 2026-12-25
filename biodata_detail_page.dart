
import 'package:flutter/material.dart';
import '../services/contact_request_service.dart';

const Color _green = Color(0xFF087B56);
const Color _gold = Color(0xFFC49A42);

class BiodataDetailPage extends StatefulWidget {
  final String biodataId;
  final Map<String, dynamic> data;

  const BiodataDetailPage({
    super.key,
    required this.biodataId,
    required this.data,
  });

  @override
  State<BiodataDetailPage> createState() =>
      _BiodataDetailPageState();
}

class _BiodataDetailPageState extends State<BiodataDetailPage> {
  bool sending = false;

  String value(String key) {
    final v = widget.data[key];
    if (v == null || v.toString().trim().isEmpty) {
      return 'উল্লেখ নেই';
    }
    return v.toString();
  }

  bool get isMale => value('gender') == 'পাত্র';

  Future<void> _sendRequest() async {
    if (sending) return;

    setState(() => sending = true);

    try {
      await ContactRequestService().sendRequest(
        targetUid: widget.biodataId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('যোগাযোগের অনুরোধ পাঠানো হয়েছে।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('অনুরোধ পাঠানো যায়নি: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => sending = false);
      }
    }
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _green,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(color: _gold, thickness: 1),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _item(String title, String key) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          const Text(':  '),
          Expanded(
            flex: 6,
            child: Text(
              value(key),
              style: const TextStyle(
                color: Colors.black87,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profilePhoto() {
    final imageUrl = value('imageUrl');

    return Container(
      width: 142,
      height: 142,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFE1F2EA),
        border: Border.all(color: _gold, width: 3),
      ),
      child: ClipOval(
        child: imageUrl != 'উল্লেখ নেই'
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Icon(
      isMale ? Icons.person : Icons.person_2,
      size: 85,
      color: _green,
    );
  }

  @override
  Widget build(BuildContext context) {
    final age = value('age');
    final ageText = age == 'উল্লেখ নেই' ? age : '$age বছর';

    return Scaffold(
      appBar: AppBar(
        title: const Text('সম্পূর্ণ বায়োডাটা'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: const Color(0xFFF2F8F4),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _profilePhoto(),
                  const SizedBox(height: 14),
                  Text(
                    value('name'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _green,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value('gender'),
                    style: const TextStyle(
                      color: _gold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$ageText • ${value('district')}, ${value('upazila')}',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          _section('ব্যক্তিগত তথ্য', [
            _item('বায়োডাটার ধরন', 'gender'),
            _item('নাম', 'name'),
            _item('বয়স', 'age'),
            _item('জেলা', 'district'),
            _item('উপজেলা', 'upazila'),
            _item('শিক্ষাগত যোগ্যতা', 'education'),
            _item('পেশা', 'profession'),
            _item('বৈবাহিক অবস্থা', 'maritalStatus'),
            _item('গায়ের রং', 'complexion'),
            _item('উচ্চতা', 'height'),
          ]),

          _section('পারিবারিক তথ্য', [
            _item('বাবার নাম', 'fatherName'),
            _item('বাবার পেশা', 'fatherProfession'),
            _item('মায়ের নাম', 'motherName'),
            _item('মায়ের পেশা', 'motherProfession'),
            _item('ভাই-বোনের সংখ্যা', 'siblingsCount'),
            _item('পরিবারে অবস্থান', 'birthOrder'),
            _item('আর্থিক অবস্থা', 'familyFinancialCondition'),
            _item('পরিবারের ধরন', 'familyType'),
          ]),

          _section('পেশাগত তথ্য', [
            _item('কাজের ধরন', 'jobType'),
            _item('প্রতিষ্ঠানের নাম', 'institution'),
            _item('পদবি', 'designation'),
          ]),

          _section('জীবনসঙ্গী সম্পর্কে প্রত্যাশা', [
            Text(
              value('preferredPartner'),
              style: const TextStyle(height: 1.6),
            ),
          ]),

          const SizedBox(height: 8),

          SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
              ),
              onPressed: sending ? null : _sendRequest,
              icon: const Icon(Icons.contact_phone),
              label: Text(
                sending
                    ? 'অনুরোধ পাঠানো হচ্ছে...'
                    : 'যোগাযোগের অনুরোধ',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),
          const Text(
            'বিবাহ সন্ধান • সম্মতি ও গোপনীয়তার প্রতি শ্রদ্ধাশীল',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
