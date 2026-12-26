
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
  bool _sending = false;

  String value(String key) {
    final result = widget.data[key]?.toString().trim() ?? '';
    return result.isEmpty ? 'উল্লেখ করা হয়নি' : result;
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

  Widget _section(
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8DFC9)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: _green),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _green,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(color: _gold, height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _info(String label, String text) {
    if (text == 'উল্লেখ করা হয়নি') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                height: 1.45,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ছবি না থাকলে লিঙ্গ অনুযায়ী অ্যাভাটার দেখাবে।
  Widget _portrait() {
    final imageUrl =
        widget.data['imageUrl']?.toString().trim() ?? '';

    final isMale = value('gender') == 'পাত্র';

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _gold, width: 3),
      ),
      child: ClipOval(
        child: SizedBox(
          width: 132,
          height: 132,
          child: imageUrl.isEmpty
              ? _GenderAvatar(isMale: isMale)
              : Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return _GenderAvatar(isMale: isMale);
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return _GenderAvatar(isMale: isMale);
                  },
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final gender = value('gender');

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F4),
      appBar: AppBar(
        title: const Text('সম্পূর্ণ বায়োডাটা'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_green, Color(0xFF07563F)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Text(
                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'বিবাহ সন্ধান',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'হালাল পন্থায় নতুন সম্পর্কের সন্ধানে',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 22),
                _portrait(),
                const SizedBox(height: 14),
                Text(
                  value('name'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  gender,
                  style: const TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'আবেদন নম্বর: ${widget.biodataId}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          _section(
            'ব্যক্তিগত পরিচিতি',
            Icons.person_outline,
            [
              _info(
                'বয়স',
                data['age'] == null
                    ? 'উল্লেখ করা হয়নি'
                    : '${data['age']} বছর',
              ),
              _info('বৈবাহিক অবস্থা', value('maritalStatus')),
              _info('শিক্ষাগত যোগ্যতা', value('education')),
              _info('পেশা', value('profession')),
              _info('জেলা', value('district')),
              _info('উপজেলা', value('upazila')),
              _info('গায়ের রং', value('complexion')),
              _info('উচ্চতা', value('height')),
            ],
          ),

          _section(
            'পারিবারিক পরিচিতি',
            Icons.family_restroom,
            [
              _info('পিতার নাম', value('fatherName')),
              _info('পিতার পেশা', value('fatherProfession')),
              _info('মাতার নাম', value('motherName')),
              _info('মাতার পেশা', value('motherProfession')),
              _info('ভাই-বোন', value('siblingsCount')),
              _info('সন্তান হিসেবে অবস্থান', value('birthOrder')),
              _info('পরিবারের ধরন', value('familyType')),
              _info(
                'আর্থিক অবস্থা',
                value('familyFinancialCondition'),
              ),
            ],
          ),

          _section(
            'পেশাগত পরিচিতি',
            Icons.work_outline,
            [
              _info('কাজের ধরন', value('jobType')),
              _info('প্রতিষ্ঠান', value('institution')),
              _info('পদবি', value('designation')),
            ],
          ),

          _section(
            'জীবনসঙ্গী সম্পর্কে প্রত্যাশা',
            Icons.favorite_outline,
            [
              Text(
                value('preferredPartner'),
                style: const TextStyle(
                  height: 1.7,
                  fontSize: 15,
                ),
              ),
            ],
          ),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F2EC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'বাল্যবিবাহ নয়—১৮ বছরের আগে বিয়ে নয়। '
              'প্রাপ্তবয়স্কদের সম্মতিতেই হোক সুন্দর দাম্পত্যের শুরু।',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _green,
                fontWeight: FontWeight.w600,
                height: 1.6,
              ),
            ),
          ),

          const SizedBox(height: 18),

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
          const Text(
            'বিবাহ সন্ধান • আল্লাহর সন্তুষ্টির পথে সুন্দর দাম্পত্যের প্রত্যাশা',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// পুরুষ ও নারীর জন্য আলাদা আঁকা অ্যাভাটার।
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
    final clothes = Paint()
      ..color = const Color(0xFF087B56);

    // কাঁধ ও পোশাক
    final body = Path()
      ..moveTo(w * .10, h)
      ..quadraticBezierTo(w * .15, h * .67, w * .40, h * .67)
      ..lineTo(w * .60, h * .67)
      ..quadraticBezierTo(w * .85, h * .67, w * .90, h)
      ..close();

    canvas.drawPath(body, clothes);

    if (isMale) {
      // পুরুষের মুখ
      canvas.drawOval(
        Rect.fromLTWH(w * .29, h * .17, w * .42, h * .48),
        skin,
      );

      // চুল
      final hair = Paint()..color = const Color(0xFF29231F);

      final hairPath = Path()
        ..moveTo(w * .29, h * .38)
        ..quadraticBezierTo(w * .24, h * .10, w * .50, h * .10)
        ..quadraticBezierTo(w * .76, h * .10, w * .71, h * .38)
        ..quadraticBezierTo(w * .63, h * .25, w * .50, h * .27)
        ..quadraticBezierTo(w * .37, h * .25, w * .29, h * .38)
        ..close();

      canvas.drawPath(hairPath, hair);

      // কলার
      final collar = Paint()
        ..color = _gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;

      canvas.drawLine(
        Offset(w * .40, h * .70),
        Offset(w * .50, h * .80),
        collar,
      );

      canvas.drawLine(
        Offset(w * .60, h * .70),
        Offset(w * .50, h * .80),
        collar,
      );
    } else {
      // নারীর হিজাব
      final scarf = Paint()..color = _gold;

      final scarfPath = Path()
        ..moveTo(w * .16, h * .48)
        ..quadraticBezierTo(w * .12, h * .07, w * .50, h * .07)
        ..quadraticBezierTo(w * .88, h * .07, w * .84, h * .48)
        ..lineTo(w * .93, h)
        ..lineTo(w * .07, h)
        ..close();

      canvas.drawPath(scarfPath, scarf);

      // মুখ
      canvas.drawOval(
        Rect.fromLTWH(w * .31, h * .19, w * .38, h * .43),
        skin,
      );

      // হিজাবের মাথার অংশ
      final hijab = Paint()..color = const Color(0xFF07563F);

      final hijabPath = Path()
        ..moveTo(w * .27, h * .43)
        ..quadraticBezierTo(w * .22, h * .12, w * .50, h * .12)
        ..quadraticBezierTo(w * .78, h * .12, w * .73, h * .43)
        ..quadraticBezierTo(w * .68, h * .25, w * .50, h * .27)
        ..quadraticBezierTo(w * .32, h * .25, w * .27, h * .43)
        ..close();

      canvas.drawPath(hijabPath, hijab);

      // হিজাবের সোনালি বর্ডার
      final border = Paint()
        ..color = _gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;

      canvas.drawArc(
        Rect.fromLTWH(w * .27, h * .13, w * .46, h * .53),
        3.14,
        3.14,
        false,
        border,
      );
    }

    // চোখ ও মুখের হাসি
    final features = Paint()
      ..color = const Color(0xFF49352C)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(w * .40, h * .43),
      Offset(w * .45, h * .43),
      features,
    );

    canvas.drawLine(
      Offset(w * .55, h * .43),
      Offset(w * .60, h * .43),
      features,
    );

    canvas.drawArc(
      Rect.fromLTWH(w * .43, h * .46, w * .14, h * .08),
      0.15,
      2.85,
      false,
      features,
    );

    // পোশাকে সোনালি নকশা
    canvas.drawCircle(
      Offset(w * .50, h * .87),
      w * .035,
      Paint()..color = _gold,
    );
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter oldDelegate) {
    return oldDelegate.isMale != isMale;
  }
}
