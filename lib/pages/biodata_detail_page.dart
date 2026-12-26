
import 'package:flutter/material.dart';
import '../services/contact_request_service.dart';

const Color _green = Color(0xFF087B56);
const Color _darkGreen = Color(0xFF064A35);
const Color _gold = Color(0xFFC49A42);
const Color _background = Color(0xFFF4F6F1);

class BiodataDetailPage extends StatefulWidget {
  final String biodataId;
  final Map<String, dynamic> data;

  const BiodataDetailPage({
    super.key,
    required this.biodataId,
    required this.data,
  });

  @override
  State<BiodataDetailPage> createState() => _BiodataDetailPageState();
}

class _BiodataDetailPageState extends State<BiodataDetailPage> {
  bool _sending = false;

  String value(String key) {
    return widget.data[key]?.toString().trim() ?? '';
  }

  String get biodataCode {
    final id = widget.biodataId.toUpperCase();
    return 'BS-${id.length > 8 ? id.substring(0, 8) : id}';
  }

  String get address {
    final upazila = value('upazila');
    final district = value('district');

    if (upazila.isEmpty) return district;
    if (district.isEmpty) return upazila;
    return '$upazila, $district';
  }

  Future<void> _sendContactRequest() async {
    if (_sending) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text('যোগাযোগের আবেদন'),
        content: const Text(
          'আপনি কি এই বায়োডাটায় যোগাযোগের আবেদন পাঠাতে চান?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('না'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _green,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('হ্যাঁ, পাঠান'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _sending = true);

    try {
      await ContactRequestService().sendRequest(
        targetUid: widget.biodataId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('আবেদন জমা হয়েছে। জাযাকুমুল্লাহ।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('আবেদন পাঠানো যায়নি: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Widget _avatar() {
    final isMale = value('gender') == 'পাত্র';

    return Container(
      width: 142,
      height: 142,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: _gold, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipOval(
        child: value('imageUrl').isEmpty
            ? _GenderAvatar(isMale: isMale)
            : Image.network(
                value('imageUrl'),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _GenderAvatar(isMale: isMale),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return _GenderAvatar(isMale: isMale);
                },
              ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 25, 18, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_darkGreen, _green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _gold, width: 1.5),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.auto_awesome,
            color: _gold,
            size: 27,
          ),
          const SizedBox(height: 5),
          const Text(
            'বিবাহ সন্ধান',
            style: TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'হালাল উপায়ে জীবনসঙ্গী খুঁজুন',
            style: TextStyle(
              color: Color(0xFFE5EBD9),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          _avatar(),
          const SizedBox(height: 14),
          Text(
            value('name').isEmpty ? 'নাম উল্লেখ নেই' : value('name'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.13),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _gold.withOpacity(0.8),
              ),
            ),
            child: Text(
              value('gender').isEmpty ? 'বায়োডাটা' : value('gender'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'বায়োডাটা আইডি: $biodataCode',
              style: const TextStyle(
                color: _darkGreen,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    final visible = children.where((item) => item is! SizedBox).toList();

    if (visible.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 15),
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE6EBDD)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: _green.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: _green, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: _darkGreen,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: Color(0xFFE8EDE5)),
          ),
          ...visible,
        ],
      ),
    );
  }

  Widget _item(String label, String text) {
    if (text.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(color: Colors.black45),
          ),
          Expanded(
            flex: 6,
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF26352D),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _preference() {
    final text = value('preferredPartner');
    if (text.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9E9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withOpacity(0.6)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF344238),
          fontSize: 14,
          height: 1.7,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final age = widget.data['age'];

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'সম্পূর্ণ বায়োডাটা',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _darkGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 13, 13, 20),
        children: [
          _header(),

          _section(
            'ব্যক্তিগত পরিচিতি',
            Icons.person_outline,
            [
              _item('বয়স', age == null ? '' : '$age বছর'),
              _item('উচ্চতা', value('height')),
              _item('শিক্ষাগত যোগ্যতা', value('education')),
              _item('পেশা', value('profession')),
              _item('বৈবাহিক অবস্থা', value('maritalStatus')),
              _item('ঠিকানা', address),
              _item('গায়ের রং', value('complexion')),
            ],
          ),

          _section(
            'পারিবারিক পরিচিতি',
            Icons.family_restroom,
            [
              _item('পিতার নাম', value('fatherName')),
              _item('পিতার পেশা', value('fatherProfession')),
              _item('মাতার নাম', value('motherName')),
              _item('মাতার পেশা', value('motherProfession')),
              _item('ভাই-বোন', value('siblingsCount')),
              _item('পরিবারে অবস্থান', value('birthOrder')),
              _item('পরিবারের ধরন', value('familyType')),
              _item('পারিবারিক আর্থিক অবস্থা',
                  value('familyFinancialCondition')),
            ],
          ),

          _section(
            'পেশাগত পরিচিতি',
            Icons.work_outline,
            [
              _item('কাজের ধরন', value('jobType')),
              _item('প্রতিষ্ঠান', value('institution')),
              _item('পদবি', value('designation')),
            ],
          ),

          _section(
            'পছন্দের জীবনসঙ্গী',
            Icons.favorite_border,
            [_preference()],
          ),

          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: _darkGreen,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _gold),
            ),
            child: const Column(
              children: [
                Icon(Icons.mosque, color: _gold, size: 27),
                SizedBox(height: 7),
                Text(
                  'আল্লাহই উত্তম পরিকল্পনাকারী',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Container(
            margin: const EdgeInsets.only(top: 13),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F1E9),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Text(
              'বাল্যবিবাহকে না বলি। ১৮ বছরের আগে বিয়ে নয়। '
              'যৌতুককে না বলি। হালাল উপায়ে বিয়ে করুন।',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _darkGreen,
                fontWeight: FontWeight.w600,
                height: 1.6,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            height: 53,
            child: FilledButton.icon(
              onPressed: _sending ? null : _sendContactRequest,
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              icon: _sending
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.contact_phone_outlined),
              label: Text(
                _sending
                    ? 'আবেদন পাঠানো হচ্ছে...'
                    : 'যোগাযোগের আবেদন পাঠান',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GenderAvatar extends StatelessWidget {
  final bool isMale;

  const _GenderAvatar({required this.isMale});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFE6F0E8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: -17,
            child: Container(
              width: 112,
              height: 82,
              decoration: BoxDecoration(
                color: isMale ? _green : _darkGreen,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(55),
                ),
              ),
            ),
          ),
          if (!isMale)
            Positioned(
              top: 17,
              child: Container(
                width: 104,
                height: 117,
                decoration: const BoxDecoration(
                  color: _darkGreen,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(55),
                    bottom: Radius.circular(24),
                  ),
                ),
              ),
            ),
          Positioned(
            top: isMale ? 31 : 38,
            child: Container(
              width: 65,
              height: 77,
              decoration: BoxDecoration(
                color: const Color(0xFFE8B995),
                borderRadius: BorderRadius.circular(32),
              ),
            ),
          ),
          if (isMale)
            Positioned(
              top: 24,
              child: Container(
                width: 55,
                height: 19,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF9E9),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: _gold, width: 1.5),
                ),
              ),
            ),
          Positioned(
            top: 62,
            child: Row(
              children: [
                _eye(),
                const SizedBox(width: 19),
                _eye(),
              ],
            ),
          ),
          Positioned(
            top: 87,
            child: Container(
              width: 14,
              height: 6,
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Color(0xFF81513E),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          if (!isMale)
            Positioned(
              top: 39,
              child: Container(
                width: 73,
                height: 8,
                decoration: BoxDecoration(
                  color: _gold,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _eye() {
    return Container(
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        color: Color(0xFF49352C),
        shape: BoxShape.circle,
      ),
    );
  }
}
