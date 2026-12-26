
import 'package:flutter/material.dart';
import '../services/contact_request_service.dart';

const Color _green = Color(0xFF087B56);
const Color _darkGreen = Color(0xFF064A35);
const Color _gold = Color(0xFFC49A42);
const Color _cream = Color(0xFFFFF9E9);
const Color _line = Color(0xFFE4D39D);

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
  bool _sending = false;

  String value(String key) {
    final result = widget.data[key]?.toString().trim() ?? '';
    return result.isEmpty ? '' : result;
  }

  String get biodataCode {
    final uid = widget.biodataId.toUpperCase();
    final shortId = uid.length > 8 ? uid.substring(0, 8) : uid;
    return 'BMG$shortId';
  }

  String get address {
    final upazila = value('upazila');
    final district = value('district');

    if (upazila.isEmpty && district.isEmpty) return '';
    if (upazila.isEmpty) return district;
    if (district.isEmpty) return upazila;
    return '$upazila, $district';
  }

  Future<void> _sendContactRequest() async {
    if (_sending) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
            onPressed: () => Navigator.pop(context, true),
            child: const Text('হ্যাঁ, আবেদন পাঠান'),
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

  Widget _portrait() {
    final imageUrl = value('imageUrl');
    final isMale = value('gender') == 'পাত্র';

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _gold, width: 4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: SizedBox(
          width: 150,
          height: 150,
          child: imageUrl.isEmpty
              ? _GenderAvatar(isMale: isMale)
              : Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      _GenderAvatar(isMale: isMale),
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return _GenderAvatar(isMale: isMale);
                  },
                ),
        ),
      ),
    );
  }

  Widget _ornament() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(child: Divider(color: _gold, thickness: 1.3)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 9),
          child: Icon(Icons.local_florist, color: _gold, size: 24),
        ),
        Expanded(child: Divider(color: _gold, thickness: 1.3)),
      ],
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
      decoration: BoxDecoration(
        color: _cream,
        border: Border.all(color: _gold, width: 2),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: _darkGreen,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _gold, width: 2),
            ),
            child: const Text(
              'বিবাহ সন্ধান',
              style: TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'সুন্দর জীবনসঙ্গী খুঁজুন ইসলামী পথে',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _darkGreen,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 9),
          _ornament(),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 17,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: _gold, width: 2),
            ),
            child: Text(
              'বায়োডাটা আইডি: $biodataCode',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _portrait(),
          const SizedBox(height: 12),
          Text(
            value('name').isEmpty ? 'নাম উল্লেখ নেই' : value('name'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _darkGreen,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value('gender'),
            style: const TextStyle(
              color: _green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String text,
  ) {
    if (text.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: _green,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 104,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _darkGreen,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Container(
      margin: const EdgeInsets.only(top: 13, bottom: 10),
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _gold, width: 2),
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _detailsCard() {
    final age = widget.data['age'];
    final ageText = age == null ? '' : '$age বছর';

    return Column(
      children: [
        _infoRow(Icons.calendar_month, 'বয়স', ageText),
        _infoRow(Icons.height, 'উচ্চতা', value('height')),
        _infoRow(Icons.school, 'শিক্ষা', value('education')),
        _infoRow(Icons.work, 'পেশা', value('profession')),
        _infoRow(
          Icons.favorite,
          'বৈবাহিক অবস্থা',
          value('maritalStatus'),
        ),
        _infoRow(Icons.home, 'ঠিকানা', address),
        _infoRow(Icons.palette, 'গায়ের রং', value('complexion')),
      ],
    );
  }

  Widget _familyCard() {
    return Column(
      children: [
        _infoRow(Icons.person, 'পিতার নাম', value('fatherName')),
        _infoRow(Icons.work_outline, 'পিতার পেশা', value('fatherProfession')),
        _infoRow(Icons.person_outline, 'মাতার নাম', value('motherName')),
        _infoRow(Icons.work_outline, 'মাতার পেশা', value('motherProfession')),
        _infoRow(Icons.people, 'ভাই-বোন', value('siblingsCount')),
        _infoRow(Icons.family_restroom, 'পরিবারে অবস্থান', value('birthOrder')),
        _infoRow(Icons.home_work, 'পরিবারের ধরন', value('familyType')),
        _infoRow(
          Icons.account_balance_wallet,
          'আর্থিক অবস্থা',
          value('familyFinancialCondition'),
        ),
      ],
    );
  }

  Widget _professionCard() {
    return Column(
      children: [
        _infoRow(Icons.business_center, 'কাজের ধরন', value('jobType')),
        _infoRow(Icons.apartment, 'প্রতিষ্ঠান', value('institution')),
        _infoRow(Icons.badge, 'পদবি', value('designation')),
      ],
    );
  }

  Widget _preferenceCard() {
    final preference = value('preferredPartner');
    if (preference.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gold),
      ),
      child: Text(
        preference,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 15,
          height: 1.7,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F0E5),
      appBar: AppBar(
        title: const Text('সম্পূর্ণ বায়োডাটা'),
        backgroundColor: _darkGreen,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _cream,
              borderRadius: BorderRadius.circular(27),
              border: Border.all(color: _gold, width: 2),
            ),
            child: Column(
              children: [
                _header(),
                _sectionTitle('ব্যক্তিগত পরিচিতি'),
                _detailsCard(),
                _sectionTitle('পারিবারিক পরিচিতি'),
                _familyCard(),
                _sectionTitle('পেশাগত পরিচিতি'),
                _professionCard(),
                _sectionTitle('পছন্দের জীবনসঙ্গী'),
                _preferenceCard(),
                const SizedBox(height: 15),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: _darkGreen,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _gold, width: 2),
                  ),
                  child: const Text(
                    'আল্লাহই উত্তম পরিকল্পনাকারী',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F2EC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'বাল্যবিবাহকে না বলি। ১৮ বছরের আগে বিয়ে নয়। '
              'যৌতুককে না বলি। হালাল উপায়ে বিয়ে করুন।',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _darkGreen,
                fontWeight: FontWeight.w600,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            onPressed: _sending ? null : _sendContactRequest,
            style: FilledButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.contact_phone),
            label: Text(
              _sending
                  ? 'আবেদন পাঠানো হচ্ছে...'
                  : 'যোগাযোগের আবেদন পাঠান',
            ),
          ),
          const SizedBox(height: 20),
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
    return CustomPaint(
      painter: _AvatarPainter(isMale: isMale),
      child: const SizedBox.expand(),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  final bool isMale;

  const _AvatarPainter({required this.isMale});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE8F2EC),
    );

    final skin = Paint()..color = const Color(0xFFE8B995);
    final hair = Paint()..color = const Color(0xFF29231F);
    final clothes = Paint()..color = _green;

    // গলা
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .43, h * .58, w * .14, h * .19),
        Radius.circular(w * .035),
      ),
      skin,
    );

    // পোশাক ও কাঁধ
    final body = Path()
      ..moveTo(w * .06, h)
      ..lineTo(w * .06, h * .91)
      ..quadraticBezierTo(w * .12, h * .68, w * .37, h * .66)
      ..lineTo(w * .63, h * .66)
      ..quadraticBezierTo(w * .88, h * .68, w * .94, h * .91)
      ..lineTo(w * .94, h)
      ..close();

    canvas.drawPath(body, clothes);

    if (isMale) {
      // মাথার চুল
      final hairShape = Path()
        ..moveTo(w * .27, h * .43)
        ..lineTo(w * .25, h * .30)
        ..quadraticBezierTo(w * .22, h * .07, w * .50, h * .07)
        ..quadraticBezierTo(w * .78, h * .07, w * .75, h * .30)
        ..lineTo(w * .73, h * .44)
        ..quadraticBezierTo(w * .66, h * .34, w * .50, h * .34)
        ..quadraticBezierTo(w * .34, h * .34, w * .27, h * .44)
        ..close();

      canvas.drawPath(hairShape, hair);

      // কান
      canvas.drawOval(
        Rect.fromLTWH(w * .25, h * .39, w * .09, h * .15),
        skin,
      );
      canvas.drawOval(
        Rect.fromLTWH(w * .66, h * .39, w * .09, h * .15),
        skin,
      );

      // মুখ
      canvas.drawOval(
        Rect.fromLTWH(w * .30, h * .25, w * .40, h * .47),
        skin,
      );

      // টুপির নিচে চুলের রেখা
      final hairline = Path()
        ..moveTo(w * .30, h * .39)
        ..quadraticBezierTo(w * .32, h * .29, w * .50, h * .30)
        ..quadraticBezierTo(w * .68, h * .29, w * .70, h * .39)
        ..lineTo(w * .66, h * .36)
        ..quadraticBezierTo(w * .50, h * .33, w * .34, h * .36)
        ..close();

      canvas.drawPath(hairline, hair);

      // সঠিক মাপের গোল টুপি
      final capPaint = Paint()..color = const Color(0xFFF8F5E9);

      final capPath = Path()
        ..moveTo(w * .32, h * .25)
        ..lineTo(w * .32, h * .20)
        ..quadraticBezierTo(w * .32, h * .12, w * .50, h * .12)
        ..quadraticBezierTo(w * .68, h * .12, w * .68, h * .20)
        ..lineTo(w * .68, h * .25)
        ..quadraticBezierTo(w * .50, h * .29, w * .32, h * .25)
        ..close();

      canvas.drawPath(capPath, capPaint);

      canvas.drawLine(
        Offset(w * .33, h * .25),
        Offset(w * .67, h * .25),
        Paint()
          ..color = _gold
          ..strokeWidth = w * .012
          ..strokeCap = StrokeCap.round,
      );
    } else {
      // নারীর হিজাব
      final scarf = Paint()..color = _darkGreen;

      final scarfPath = Path()
        ..moveTo(w * .18, h * .53)
        ..lineTo(w * .18, h * .36)
        ..quadraticBezierTo(w * .15, h * .06, w * .50, h * .06)
        ..quadraticBezierTo(w * .85, h * .06, w * .82, h * .36)
        ..lineTo(w * .82, h * .53)
        ..lineTo(w * .98, h)
        ..lineTo(w * .02, h)
        ..close();

      canvas.drawPath(scarfPath, scarf);

      // মুখ
      canvas.drawOval(
        Rect.fromLTWH(w * .32, h * .20, w * .36, h * .43),
        skin,
      );

      // চোখ ও মুখের অভিব্যক্তি
      final features = Paint()
        ..color = const Color(0xFF49352C)
        ..strokeWidth = w * .018
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(w * .40, h * .43),
        Offset(w * .46, h * .43),
        features,
      );

      canvas.drawLine(
        Offset(w * .54, h * .43),
        Offset(w * .60, h * .43),
        features,
      );

      canvas.drawArc(
        Rect.fromLTWH(w * .44, h * .48, w * .12, h * .06),
        0.15,
        2.85,
        false,
        Paint()
          ..color = const Color(0xFF49352C)
          ..strokeWidth = w * .014
          ..style = PaintingStyle.stroke,
      );

      return;
    }

    // পুরুষের চোখ ও হাসি
    final features = Paint()
      ..color = const Color(0xFF49352C)
      ..strokeWidth = w * .018
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(w * .40, h * .46),
      Offset(w * .46, h * .46),
      features,
    );

    canvas.drawLine(
      Offset(w * .54, h * .46),
      Offset(w * .60, h * .46),
      features,
    );

    canvas.drawArc(
      Rect.fromLTWH(w * .43, h * .50, w * .14, h * .075),
      0.15,
      2.85,
      false,
      features,
    );
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter oldDelegate) {
    return oldDelegate.isMale != isMale;
  }
}
