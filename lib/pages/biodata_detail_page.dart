
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/contact_request_service.dart';
import '../services/direct_contact_service.dart';
import 'direct_contact_page.dart';

const Color _green = Color(0xFF075B3C);
const Color _deepGreen = Color(0xFF03452F);
const Color _gold = Color(0xFFC49A42);
const Color _cream = Color(0xFFFFF9E8);
const Color _paper = Color(0xFFFFFDF4);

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

  String value(String key) =>
      widget.data[key]?.toString().trim() ?? '';

  bool get isMale => value('gender') == 'পাত্র';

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
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendDirectContactRequest() async {
    if (_sending) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('সরাসরি যোগাযোগের আবেদন'),
        content: const Text(
          'এই সদস্যের কাছে সরাসরি যোগাযোগের আবেদন পাঠাতে চান? '
          'হাদীয়া আপনার নিজের পেশা অনুযায়ী নির্ধারিত হবে। প্রাপকের সম্মতি বিনামূল্যে।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('আবেদন পাঠান'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _sending = true);
    try {
      await DirectContactService().createRequest(targetUid: widget.biodataId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সরাসরি যোগাযোগের আবেদন জমা হয়েছে।')),
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DirectContactPage()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('আবেদন পাঠানো যায়নি: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ছবি না থাকলে লিঙ্গ অনুযায়ী কার্টুন অ্যাভাটার।
  Widget _defaultAvatar() {
    return Image.asset(
      isMale
          ? 'assets/bibaho_groom_avatar_final.png'
          : 'assets/bibaho_bride_avatar_final.png',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => Container(
        color: _cream,
        child: Icon(
          Icons.person,
          size: 85,
          color: _green,
        ),
      ),
    );
  }

  Widget _portrait() {
    final imageUrl = value('imageUrl');

    return Container(
      width: 174,
      height: 174,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _cream,
        border: Border.all(color: _gold, width: 3),
        boxShadow: [
          BoxShadow(
            color: _deepGreen.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: imageUrl.isEmpty
            ? _defaultAvatar()
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, __, ___) => _defaultAvatar(),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return _defaultAvatar();
                },
              ),
      ),
    );
  }

  Widget _ornamentalHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: _deepGreen,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _gold, width: 1.5),
          ),
          child: const Text(
            'বিবাহ সন্ধান',
            style: TextStyle(
              color: _cream,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'সুন্দর জীবনসঙ্গী খুঁজুন ইসলামী পথে',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _deepGreen,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            const Expanded(
              child: Divider(color: _gold, thickness: 1.3),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.local_florist,
                color: _gold,
                size: 23,
              ),
            ),
            const Expanded(
              child: Divider(color: _gold, thickness: 1.3),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: _gold, width: 2),
          ),
          child: Text(
            'বায়োডাটা আইডি: $biodataCode',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 15),
        _portrait(),
        const SizedBox(height: 12),
        Text(
          value('name').isEmpty ? 'নাম উল্লেখ নেই' : value('name'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _deepGreen,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 23,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: _gold, width: 1.5),
          ),
          child: Text(
            value('gender').isEmpty
                ? (isMale ? 'পাত্র' : 'পাত্রী')
                : value('gender'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Container(
      margin: const EdgeInsets.only(top: 13, bottom: 8),
      padding: const EdgeInsets.symmetric(
        horizontal: 17,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _gold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _green.withOpacity(0.12),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String text,
  ) {
    if (text.trim().isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _gold.withOpacity(0.65),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: const BoxDecoration(
              color: _green,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _cream, size: 18),
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 94,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: _deepGreen,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoGroup(List<Widget> rows) {
    final visible = rows.where((row) => row is! SizedBox).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Column(children: visible);
  }

  Widget _partnerSection() {
    final text = value('preferredPartner');
    if (text.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        _sectionTitle('পছন্দের জীবনসঙ্গী'),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 5,
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 14,
              height: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _poster() {
    final age = widget.data['age'];

    return CustomPaint(
      painter: _PosterDecorationPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ornamentalHeader(),

            _sectionTitle('ব্যক্তিগত পরিচিতি'),
            _infoGroup([
              _infoRow(
                Icons.calendar_month,
                'বয়স',
                age == null ? '' : '$age বছর',
              ),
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
            ]),

            if ([
              value('fatherName'),
              value('fatherProfession'),
              value('motherName'),
              value('motherProfession'),
              value('siblingsCount'),
              value('birthOrder'),
              value('familyType'),
              value('familyFinancialCondition'),
            ].any((v) => v.isNotEmpty)) ...[
              _sectionTitle('পারিবারিক পরিচিতি'),
              _infoGroup([
                _infoRow(Icons.person, 'পিতার নাম', value('fatherName')),
                _infoRow(
                  Icons.work_outline,
                  'পিতার পেশা',
                  value('fatherProfession'),
                ),
                _infoRow(
                  Icons.person_outline,
                  'মাতার নাম',
                  value('motherName'),
                ),
                _infoRow(
                  Icons.work_outline,
                  'মাতার পেশা',
                  value('motherProfession'),
                ),
                _infoRow(Icons.people, 'ভাই-বোন', value('siblingsCount')),
                _infoRow(
                  Icons.format_list_numbered,
                  'পরিবারে অবস্থান',
                  value('birthOrder'),
                ),
                _infoRow(
                  Icons.family_restroom,
                  'পরিবারের ধরন',
                  value('familyType'),
                ),
                _infoRow(
                  Icons.account_balance,
                  'আর্থিক অবস্থা',
                  value('familyFinancialCondition'),
                ),
              ]),
            ],

            if ([
              value('jobType'),
              value('institution'),
              value('designation'),
            ].any((v) => v.isNotEmpty)) ...[
              _sectionTitle('পেশাগত পরিচিতি'),
              _infoGroup([
                _infoRow(
                  Icons.business_center,
                  'কাজের ধরন',
                  value('jobType'),
                ),
                _infoRow(
                  Icons.apartment,
                  'প্রতিষ্ঠান',
                  value('institution'),
                ),
                _infoRow(Icons.badge, 'পদবি', value('designation')),
              ]),
            ],

            _partnerSection(),

            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: _deepGreen,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(35),
                ),
                border: Border.all(color: _gold, width: 2),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('ـــــ', style: TextStyle(color: _cream)),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'আল্লাহই উত্তম পরিকল্পনাকারী',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _cream,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Text('ـــــ', style: TextStyle(color: _cream)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F2E9),
      appBar: AppBar(
        title: const Text(
          'সম্পূর্ণ বায়োডাটা',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _deepGreen,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 13, 12, 20),
        children: [
          _poster(),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'যোগাযোগ মাধ্যম',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _deepGreen,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'আপনার পছন্দ অনুযায়ী একটি পদ্ধতি নির্বাচন করুন। উভয় পদ্ধতিতে শুধু আবেদনকারী হাদীয়া দেবেন।',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.4),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _sending ? null : _sendContactRequest,
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.support_agent),
                    label: const Text(
                      'মধ্যস্থতাকারীর মাধ্যমে যোগাযোগ',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: _sending ? null : _sendDirectContactRequest,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _deepGreen,
                      side: const BorderSide(color: _green, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.chat),
                    label: const Text(
                      'সরাসরি যোগাযোগ',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                if (_sending) ...[
                  const SizedBox(height: 10),
                  const Center(child: CircularProgressIndicator()),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterDecorationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final border = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final thinGold = Paint()
      ..color = _gold.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final fillGreen = Paint()
      ..color = _deepGreen
      ..style = PaintingStyle.fill;

    final fillGold = Paint()
      ..color = _gold
      ..style = PaintingStyle.fill;

    final rect = Rect.fromLTWH(
      2,
      2,
      size.width - 4,
      size.height - 4,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(19)),
      border,
    );

    for (final side in [0.0, size.width]) {
      for (final top in [0.0, size.height]) {
        final x = side == 0 ? 13.0 : size.width - 13;
        final y = top == 0 ? 13.0 : size.height - 13;

        canvas.drawCircle(Offset(x, y), 5, fillGold);
        canvas.drawCircle(Offset(x, y), 10, thinGold);
        canvas.drawCircle(Offset(x, y), 15, thinGold);
      }
    }

    _drawLantern(canvas, const Offset(15, 85), fillGold, border);
    _drawLantern(
      canvas,
      Offset(size.width - 15, 85),
      fillGold,
      border,
    );

    _drawMosque(canvas, Offset(0, size.height - 42), fillGreen);
    _drawMosque(
      canvas,
      Offset(size.width, size.height - 42),
      fillGreen,
    );

    _drawLeaves(canvas, Offset(5, size.height - 95), true);
    _drawLeaves(
      canvas,
      Offset(size.width - 5, size.height - 95),
      false,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          8,
          8,
          size.width - 16,
          size.height - 16,
        ),
        const Radius.circular(15),
      ),
      thinGold,
    );
  }

  void _drawLantern(
    Canvas canvas,
    Offset center,
    Paint gold,
    Paint outline,
  ) {
    final line = Paint()
      ..color = _gold
      ..strokeWidth = 1.5;

    canvas.drawLine(
      Offset(center.dx, center.dy - 35),
      Offset(center.dx, center.dy - 13),
      line,
    );

    final body = Rect.fromCenter(
      center: center,
      width: 15,
      height: 25,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(6)),
      gold,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(6)),
      outline,
    );

    canvas.drawLine(
      Offset(center.dx - 5, center.dy - 7),
      Offset(center.dx + 5, center.dy - 7),
      line,
    );

    canvas.drawLine(
      Offset(center.dx - 5, center.dy + 7),
      Offset(center.dx + 5, center.dy + 7),
      line,
    );

    final bottom = Path()
      ..moveTo(center.dx - 5, center.dy + 12)
      ..lineTo(center.dx, center.dy + 20)
      ..lineTo(center.dx + 5, center.dy + 12)
      ..close();

    canvas.drawPath(bottom, gold);
  }

  void _drawMosque(Canvas canvas, Offset base, Paint paint) {
    final domePaint = Paint()
      ..color = const Color(0xFFB9CDB1).withOpacity(0.45)
      ..style = PaintingStyle.fill;

    final body = Rect.fromLTWH(
      base.dx,
      base.dy - 25,
      34,
      25,
    );

    canvas.drawRect(body, domePaint);

    canvas.drawArc(
      Rect.fromLTWH(base.dx + 5, base.dy - 43, 24, 30),
      math.pi,
      math.pi,
      true,
      domePaint,
    );

    canvas.drawRect(
      Rect.fromLTWH(base.dx + 13, base.dy - 13, 8, 13),
      Paint()..color = _paper,
    );
  }

  void _drawLeaves(Canvas canvas, Offset origin, bool left) {
    final leafPaint = Paint()
      ..color = const Color(0xFF6C956A).withOpacity(0.45)
      ..style = PaintingStyle.fill;

    final stemPaint = Paint()
      ..color = _green.withOpacity(0.45)
      ..strokeWidth = 1.4;

    final direction = left ? 1.0 : -1.0;

    canvas.drawLine(
      origin,
      Offset(origin.dx + direction * 28, origin.dy - 35),
      stemPaint,
    );

    for (int i = 0; i < 4; i++) {
      final x = origin.dx + direction * (7 + i * 6);
      final y = origin.dy - (8 + i * 8);

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: 12,
          height: 6,
        ),
        leafPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
