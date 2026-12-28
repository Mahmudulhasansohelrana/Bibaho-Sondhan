import 'dart:convert';
import 'pages/support_chat_page.dart';
import 'pages/feedback_page.dart';
import 'pages/activities_page.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bd_locations/bd_locations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'services/biodata_service.dart';
import 'services/cloudinary_service.dart';
import 'services/notification_service.dart';

import 'pages/auth_page.dart';
import 'pages/admin_page.dart';
import 'pages/search_page.dart';
import 'pages/favorites_page.dart';
import 'pages/my_biodata_page.dart';
import 'pages/contact_requests_page.dart';
import 'pages/sent_contact_requests_page.dart';
import 'pages/direct_contact_page.dart';
import 'pages/payment_menu_page.dart';
import 'pages/blocked_users_page.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
  } catch (error, stackTrace) {
    runApp(StartupErrorApp(
      error: error.toString(),
      stackTrace: stackTrace.toString(),
    ));
    return;
  }


  try {
    await NotificationService.initialize();
  } catch (e) {
    debugPrint('Notification initialization failed: $e');
  }

  runApp(const BibahoSondhanApp());
}
class StartupErrorApp extends StatelessWidget {
  final String error;
  final String stackTrace;
  const StartupErrorApp({super.key, required this.error, required this.stackTrace});
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(title: const Text('বিবাহ সন্ধান — চালুর সমস্যা')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText('ত্রুটি: $error\n\nবিস্তারিত:\n$stackTrace'),
      ),
    ),
  );
}

const green = Color(0xFF087B56);
const adminUid = 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2';

final districts = BdLocations.districts
    .map((d) => d.nameBn)
    .toList();

class BibahoSondhanApp extends StatelessWidget {
  const BibahoSondhanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'বিবাহ সন্ধান',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF8FAF8),
        appBarTheme: const AppBarTheme(
          backgroundColor: green,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    PaymentMenuPage.selectedRequest.addListener(_handlePaymentNavigation);
  }

  void _handlePaymentNavigation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PaymentMenuPage()),
      );
    });
  }

  @override
  void dispose() {
    PaymentMenuPage.selectedRequest.removeListener(_handlePaymentNavigation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        onNavigate: (nextIndex) {
          if (nextIndex >= 0 && nextIndex < 5) {
            setState(() => index = nextIndex);
          }
        },
      ),
      const FirebaseSearchPage(),
      const BiodataFormPage(),
      const FavoritesPage(),
      const ProfilePage(),
    ];

    return WillPopScope(
      onWillPop: () async {
        if (index != 0) {
          setState(() => index = 0);
          return false;
        }
        return true;
      },
      child: Scaffold(
        body: pages[index],
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF006B2C),
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          clipBehavior: Clip.antiAlias,
          child: NavigationBar(
          height: 78,
          backgroundColor: const Color(0xFF006B2C),
          indicatorColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: index,
          onDestinationSelected: (v) {
            setState(() => index = v);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: Colors.white),
              selectedIcon: Icon(Icons.home_rounded, color: Color(0xFFFFE43B)),
              label: 'হোম',
            ),
            NavigationDestination(
              icon: Icon(Icons.search, color: Colors.white),
              selectedIcon: Icon(Icons.search, color: Color(0xFFFFE43B)),
              label: 'খুঁজুন',
            ),
            NavigationDestination(
              icon: Icon(Icons.post_add, color: Colors.white),
              selectedIcon: Icon(Icons.post_add, color: Color(0xFFFFE43B)),
              label: 'বায়োডাটা',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border, color: Colors.white),
              selectedIcon: Icon(Icons.favorite, color: Color(0xFFFFE43B)),
              label: 'পছন্দ',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline, color: Colors.white),
              selectedIcon: Icon(Icons.person, color: Color(0xFFFFE43B)),
              label: 'প্রোফাইল',
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  final ValueChanged<int>? onNavigate;
  const HomePage({super.key, this.onNavigate});

  static const String _coupleImage = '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';

  Future<void> _showNotificationToken(BuildContext context) async {
    try {
      final token = await NotificationService.getToken();
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('নোটিফিকেশন'),
          content: SelectableText(
            token == null || token.isEmpty
                ? 'নোটিফিকেশন টোকেন পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।'
                : 'পরীক্ষামূলক নোটিফিকেশনের জন্য FCM টোকেন:\n\n$token',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('বন্ধ করুন'),
            ),
            if (token != null && token.isNotEmpty)
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: token));
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('টোকেন কপি হয়েছে')),
                  );
                },
                child: const Text('টোকেন কপি'),
              ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('নোটিফিকেশন তথ্য পাওয়া যায়নি: $e')),
      );
    }
  }


  void _openTab(int index) => onNavigate?.call(index);

  Widget _shortcut({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF55C88A), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFF078B3D),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 29),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF101010),
                    fontSize: 15,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return SizedBox(
      height: 246,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFFDF0), Color(0xFFE8F9D9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Positioned(
            right: -2,
            top: 73,
            width: width * .55,
            height: 171,
            child: Image.memory(
              base64Decode(_coupleImage),
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
              gaplessPlayback: true,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 126,
            child: CustomPaint(
              painter: _TemplateHeaderPainter(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 7, 8, 30),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset('app_logo.jpg', fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('বিবাহ সন্ধান',
                            style: TextStyle(color: Colors.white, fontSize: 22,
                              height: 1.1, fontWeight: FontWeight.w900)),
                          SizedBox(height: 3),
                          Text('হালাল সম্পর্কের সেতুবন্ধন',
                            style: TextStyle(color: Colors.white, fontSize: 12,
                              fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'নোটিফিকেশন',
                      onPressed: () => _showNotificationToken(context),
                      icon: const Icon(Icons.notifications_rounded,
                        color: Colors.white, size: 27),
                    ),
                    IconButton(
                      tooltip: 'সেটিংস',
                      onPressed: () => _openTab(4),
                      icon: const Icon(Icons.settings_rounded,
                        color: Colors.white, size: 27),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 17,
            top: 135,
            width: width * .53,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('বাল্যবিবাহকে না বলি...',
                    style: TextStyle(color: Color(0xFF087B36),
                      fontSize: 21, fontWeight: FontWeight.w900)),
                ),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('যৌতুককে না বলি...',
                    style: TextStyle(color: Color(0xFFC9232B),
                      fontSize: 22, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF087B36),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Text('হালাল উপায়ে বিয়ে করুন',
                    maxLines: 1,
                    style: TextStyle(color: Colors.white, fontSize: 13,
                      fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 7),
                const Text('“যে ব্যক্তি বিবাহ করতে সক্ষম,\nতার উচিত বিবাহ করা।”',
                  style: TextStyle(color: Color(0xFF171717),
                    fontSize: 11, height: 1.15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('— সহীহ বুখারী: ৫০৬৬, সহীহ মুসলিম: ১৪০০ —',
                    style: TextStyle(color: Color(0xFF087B36),
                      fontSize: 8, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FFF8),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _hero(context)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(9, 9, 9, 8),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(children: [
                    Expanded(child: _shortcut(
                      icon: Icons.search_rounded,
                      title: 'পাত্র-পাত্রীর\nঅনুসন্ধান করুন',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FirebaseSearchPage()),
                      ),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _shortcut(
                      icon: Icons.post_add_rounded,
                      title: 'বায়োডাটা\nজমা দিন',
                      onTap: () => _openTab(2),
                    )),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: _shortcut(
                      icon: Icons.favorite_rounded,
                      title: 'পছন্দের তালিকা',
                      onTap: () => _openTab(3),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _shortcut(
                      icon: Icons.person_rounded,
                      title: 'আমার প্রোফাইল',
                      onTap: () => _openTab(4),
                    )),
                  ]),
                  const SizedBox(height: 7),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xFF087B36), width: 1.2),
                    ),
                    child: Column(children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF078B3D), Color(0xFF00652C)],
                          ),
                        ),
                        child: const Row(children: [
                          Icon(Icons.campaign_rounded, color: Colors.white, size: 25),
                          SizedBox(width: 8),
                          Text('আমাদের কার্যক্রম',
                            style: TextStyle(color: Colors.white, fontSize: 19,
                              fontWeight: FontWeight.w900)),
                        ]),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(4, 7, 4, 7),
                        child: ActivitiesSection(),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFDDFBDD), Color(0xFFBFEFC7)],
                      ),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xFF48C878), width: 1.2),
                    ),
                    child: Row(children: [
                      const Icon(Icons.verified_user_rounded,
                        color: Color(0xFF078B3D), size: 43),
                      const SizedBox(width: 9),
                      const Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('নিরাপদ ও বিশ্বাসযোগ্য প্ল্যাটফর্ম',
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Color(0xFF087B36),
                              fontSize: 16, fontWeight: FontWeight.w900)),
                          SizedBox(height: 2),
                          Text('শুধু মুসলিমদের জন্য, হালাল সম্পর্ক গড়ার উদ্যোগ',
                            maxLines: 2,
                            style: TextStyle(color: Color(0xFF1D3526),
                              fontSize: 10, fontWeight: FontWeight.w700)),
                        ],
                      )),
                      const SizedBox(width: 5),
                      const Icon(Icons.mosque_rounded,
                        color: Color(0xFF087B36), size: 37),
                    ]),
                  ),
                  const SizedBox(height: 10),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * .76)
      ..cubicTo(size.width * .92, size.height * .92,
          size.width * .84, size.height * .91, size.width * .76, size.height * .75)
      ..cubicTo(size.width * .63, size.height * .42,
          size.width * .57, size.height * .34, size.width * .48, size.height * .56)
      ..cubicTo(size.width * .34, size.height * .91,
          size.width * .22, size.height * 1.03, 0, size.height * .86)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF006B2C));
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFFFD84A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ActivitiesInfoLandingPage extends StatelessWidget {
  const ActivitiesInfoLandingPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('আমাদের কার্যক্রম'),
      backgroundColor: green,
      foregroundColor: Colors.white,
    ),
    body: const SingleChildScrollView(
      padding: EdgeInsets.all(14),
      child: ActivitiesSection(),
    ),
  );
}

class BiodataFormPage extends StatefulWidget {
  const BiodataFormPage({super.key});

  @override
  State<BiodataFormPage> createState() => _BiodataFormPageState();
}

class _BiodataFormPageState extends State<BiodataFormPage> {
  final formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();
  XFile? _selectedImage;
  bool _isUploadingImage = false;

  Future<void> _pickBiodataImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked == null || !mounted) return;

      final size = await picked.length();

      if (size > CloudinaryService.maxImageSize) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ছবির আকার ১ MB-এর বেশি। ছোট ছবি নির্বাচন করুন।'),
          ),
        );
        return;
      }

      final extension = picked.path.split('.').last.toLowerCase();

      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('শুধু JPG, PNG অথবা WebP ছবি নির্বাচন করুন।'),
          ),
        );
        return;
      }

      setState(() => _selectedImage = picked);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ছবি নির্বাচন করা যায়নি: $e')),
      );
    }
  }

  final name = TextEditingController();
  final age = TextEditingController();
  final education = TextEditingController();
  final profession = TextEditingController();

  final fatherName = TextEditingController();
  final fatherProfession = TextEditingController();
  final motherName = TextEditingController();
  final motherProfession = TextEditingController();
  final siblingsCount = TextEditingController();
  final birthOrder = TextEditingController();
  final institution = TextEditingController();
  final designation = TextEditingController();
  final complexion = TextEditingController();
  final height = TextEditingController();
  final preferredPartner = TextEditingController();

  String gender = 'পাত্র';
  String district = districts.first;
  String upazila = '';
  String marital = 'অবিবাহিত';
  String familyType = 'একক পরিবার';
  String jobType = 'অন্যান্য';
  String familyFinancialCondition = 'মধ্যবিত্ত';

  List<Upazila> get upazilaOptions {
    final selected = BdLocations.searchDistricts(district);
    if (selected.isEmpty) return [];
    return BdLocations.getUpazilasByDistrict(selected.first.id);
  }

  @override
  void dispose() {
    name.dispose();
    age.dispose();
    education.dispose();
    profession.dispose();
    fatherName.dispose();
    fatherProfession.dispose();
    motherName.dispose();
    motherProfession.dispose();
    siblingsCount.dispose();
    birthOrder.dispose();
    institution.dispose();
    designation.dispose();
    complexion.dispose();
    height.dispose();
    preferredPartner.dispose();
    super.dispose();
  }

  Widget field(
    TextEditingController c,
    String label, {
    bool required = false,
    bool number = false,
    int lines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: lines,
        keyboardType:
            number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if (required && (v == null || v.trim().isEmpty)) {
            return '$label লিখুন';
          }
          if (number &&
              v != null &&
              v.trim().isNotEmpty &&
              int.tryParse(v.trim()) == null) {
            return 'সঠিক সংখ্যা লিখুন';
          }
          return null;
        },
      ),
    );
  }

  Widget dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: options
            .map((v) => DropdownMenuItem(value: v, child: Text(v)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('বায়োডাটা তৈরি')),
        body: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'ব্যক্তিগত তথ্য',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              dropdown(
                'বায়োডাটার ধরন',
                gender,
                ['পাত্র', 'পাত্রী'],
                (v) => setState(() => gender = v!),
              ),
              field(name, 'পূর্ণ নাম', required: true),
              field(age, 'বয়স (বছর)', number: true),
              dropdown('জেলা', district, districts, (v) {
                setState(() {
                  district = v!;
                  upazila = '';
                });
              }),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  value: upazila.isEmpty ? null : upazila,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'উপজেলা'),
                  items: upazilaOptions
                      .map(
                        (u) => DropdownMenuItem(
                          value: u.nameBn,
                          child: Text(u.nameBn),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => upazila = v ?? ''),
                ),
              ),
              field(education, 'শিক্ষাগত যোগ্যতা', required: true),
              field(profession, 'পেশা', required: true),
              dropdown(
                'বৈবাহিক অবস্থা',
                marital,
                ['অবিবাহিত', 'বিবাহিত', 'তালাকপ্রাপ্ত', 'বিধবা/বিপত্নীক'],
                (v) => setState(() => marital = v!),
              ),
              const SizedBox(height: 12),
              const Text(
                'পারিবারিক তথ্য',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              field(fatherName, 'পিতার নাম'),
              field(fatherProfession, 'পিতার পেশা'),
              field(motherName, 'মাতার নাম'),
              field(motherProfession, 'মাতার পেশা'),
              field(siblingsCount, 'ভাই-বোনের সংখ্যা', number: true),
              field(birthOrder, 'পরিবারে আপনার অবস্থান'),
              dropdown(
                'পারিবারিক অবস্থা',
                familyFinancialCondition,
                ['নিম্নবিত্ত', 'নিম্ন-মধ্যবিত্ত', 'মধ্যবিত্ত', 'উচ্চ-মধ্যবিত্ত', 'উচ্চবিত্ত'],
                (v) => setState(() => familyFinancialCondition = v!),
              ),
              dropdown(
                'পরিবারের ধরন',
                familyType,
                ['একক পরিবার', 'যৌথ পরিবার'],
                (v) => setState(() => familyType = v!),
              ),
              dropdown(
                'পেশার ধরন',
                jobType,
                ['সরকারি চাকরি', 'বেসরকারি চাকরি', 'ব্যবসা', 'শিক্ষার্থী', 'বেকার', 'অন্যান্য'],
                (v) => setState(() => jobType = v!),
              ),
              field(institution, 'প্রতিষ্ঠানের নাম'),
              field(designation, 'পদবি'),
              field(complexion, 'গায়ের রং'),
              field(height, 'উচ্চতা'),
              const SizedBox(height: 12),
              field(
                preferredPartner,
                'কেমন পাত্র/পাত্রী চান? বিস্তারিত লিখুন',
                lines: 4,
              ),
              const SizedBox(height: 12),
                            Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'বায়োডাটা ছবি (ঐচ্ছিক)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_selectedImage != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_selectedImage!.path),
                            height: 180,
                            fit: BoxFit.contain,
                          ),
                        )
                      else
                        Container(
                          height: 120,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.black12,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.add_a_photo_outlined,
                            size: 42,
                          ),
                        ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed:
                            _isUploadingImage ? null : _pickBiodataImage,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(
                          _selectedImage == null
                              ? 'গ্যালারি থেকে ছবি নির্বাচন করুন'
                              : 'অন্য ছবি নির্বাচন করুন',
                        ),
                      ),
                      if (_selectedImage != null)
                        TextButton.icon(
                          onPressed: _isUploadingImage
                              ? null
                              : () => setState(() => _selectedImage = null),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('ছবি বাদ দিন'),
                        ),
                      const Text(
                        'JPG, PNG বা WebP; সর্বোচ্চ ১ MB। ছবি দেওয়া বাধ্যতামূলক নয়।',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _isUploadingImage
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;

                        final parsedAge = int.tryParse(age.text.trim());

                        if (age.text.trim().isNotEmpty &&
                            (parsedAge == null || parsedAge < 18)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'বয়স দিলে কমপক্ষে ১৮ বছর হতে হবে।',
                              ),
                            ),
                          );
                          return;
                        }

                        if (FirebaseAuth.instance.currentUser == null) {
                          final result = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AuthPage(),
                            ),
                          );
                          if (result != true || !mounted) return;
                        }

                        try {
                          setState(() => _isUploadingImage = true);

                          String uploadedImageUrl = '';

                          if (_selectedImage != null) {
                            uploadedImageUrl =
                                await CloudinaryService().uploadBiodataImage(
                              _selectedImage!.path,
                            );
                          }

                          await BiodataService().submitBiodata(
                            name: name.text,
                            age: parsedAge,
                            gender: gender,
                            district: district,
                            upazila: upazila.trim(),
                            education: education.text,
                            profession: profession.text,
                            maritalStatus: marital,
                            fatherName: fatherName.text,
                            fatherProfession: fatherProfession.text,
                            motherName: motherName.text,
                            motherProfession: motherProfession.text,
                            siblingsCount: siblingsCount.text,
                            birthOrder: birthOrder.text,
                            familyFinancialCondition:
                                familyFinancialCondition,
                            familyType: familyType,
                            jobType: jobType,
                            institution: institution.text,
                            designation: designation.text,
                            complexion: complexion.text,
                            height: height.text,
                            preferredPartner: preferredPartner.text,
                            imageUrl: uploadedImageUrl,
                          );

                          if (!mounted) return;

                          showDialog(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('বায়োডাটা জমা হয়েছে'),
                              content: const Text(
                                'আপনার তথ্য জমা হয়েছে। অ্যাডমিন যাচাই ও অনুমোদনের পর অনুসন্ধানে দেখা যাবে।',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext),
                                  child: const Text('ঠিক আছে'),
                                ),
                              ],
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('তথ্য সংরক্ষণ হয়নি: $e'),
                            ),
                          );
                        } finally {
                          if (mounted) {
                            setState(() => _isUploadingImage = false);
                          }
                        }
                      },
                child: Text(
                  _isUploadingImage
                      ? 'জমা হচ্ছে...'
                      : 'বায়োডাটা জমা দিন',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'গোপনীয়তা: ব্যক্তিগত ফোন নম্বর বায়োডাটায় চাওয়া বা প্রকাশ করা হয় না। প্রয়োজন হলে সরাসরি যোগাযোগের ব্যক্তিগত চ্যাটে স্বেচ্ছায় নম্বর আদান-প্রদান করতে পারবেন।',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      );
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _sendingDeletionRequest = false;

  Future<void> _requestAccountDeletion(User user) async {
    if (user.uid == adminUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('অ্যাডমিন অ্যাকাউন্টের জন্য এই অপশন বন্ধ রাখা হয়েছে।'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('অ্যাকাউন্ট মুছে ফেলার অনুরোধ'),
        content: const Text(
          'আপনি কি নিশ্চিতভাবে অ্যাকাউন্ট মুছে ফেলার অনুরোধ পাঠাতে চান?\n\n'
          'অনুরোধ পাঠালেই অ্যাকাউন্ট মুছে যাবে না। অ্যাডমিন আপনার অনুরোধ যাচাই করে প্রয়োজনীয় তথ্য ও অ্যাকাউন্ট ম্যানুয়ালি মুছে দেওয়ার ব্যবস্থা করবেন।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('অনুরোধ পাঠান'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _sendingDeletionRequest = true);

    try {
      final requestRef = FirebaseFirestore.instance
          .collection('account_deletion_requests')
          .doc(user.uid);
      final existing = await requestRef.get();

      if (existing.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'আপনার অ্যাকাউন্ট মুছে ফেলার অনুরোধ আগে থেকেই জমা আছে।',
            ),
          ),
        );
        return;
      }

      await requestRef.set({
        'userId': user.uid,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'requestedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('আপনার অনুরোধ সফলভাবে জমা হয়েছে।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('অনুরোধ জমা হয়নি: $e')),
      );
    } finally {
            if (mounted) {
        setState(() => _sendingDeletionRequest = false);
      }
    }
  }
  Future<void> _shareApp() async {
    const appLink =
        'https://tinyurl.com/4rau5xju';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: appLink,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('শেয়ার করা যায়নি: $e')),
      );
    }
  }
  String _deletionStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'আপনার অনুরোধ জমা হয়েছে। অ্যাডমিন যাচাই করবেন।';
      case 'processing':
        return 'আপনার অনুরোধ প্রক্রিয়াধীন রয়েছে।';
      case 'completed':
        return 'আপনার অনুরোধ সম্পন্ন হয়েছে।';
      case 'rejected':
        return 'আপনার অনুরোধটি গ্রহণ করা হয়নি। প্রয়োজনে অ্যাডমিনের সঙ্গে যোগাযোগ করুন।';
      default:
        return 'অনুরোধের অবস্থা: $status';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('আমার প্রোফাইল')),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data;

          if (user == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_outline, size: 60, color: green),
                  const SizedBox(height: 12),
                  const Text('আপনি এখনো লগইন করেননি'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AuthPage(),
                        ),
                      );
                    },
                    child: const Text('লগইন / নিবন্ধন'),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Center(
                child: Icon(Icons.account_circle, size: 65, color: green),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(user.email ?? 'ইমেইল পাওয়া যায়নি'),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MyBiodataPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.description),
                label: const Text('আমার বায়োডাটা'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ContactRequestsPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.contact_phone),
                label: const Text('যোগাযোগের অনুরোধ'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PaymentMenuPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.payment),
                label: const Text('পেমেন্ট ও হাদীয়া'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SentContactRequestsPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.send),
                label: const Text('আমার পাঠানো অনুরোধ'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DirectContactPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.chat),
                label: const Text('সরাসরি যোগাযোগ'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BlockedUsersPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.block),
                label: const Text('ব্লক করা সদস্য'),
              ),
                            const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SupportChatPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.support_agent),
                label: const Text('এডমিনের সাথে চ্যাট'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FeedbackPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.feedback_outlined),
                label: const Text('মতামত / অভিযোগ'),
              ),
                              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _shareApp,
                icon: const Icon(Icons.share),
                label: const Text('অ্যাপ শেয়ার করুন'),
              ),
              if (user.uid == adminUid) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text('অ্যাডমিন প্যানেল'),
                ),
              ],
              if (user.uid != adminUid) ...[
                const Divider(height: 32),
                const Text(
                  'অ্যাকাউন্ট ব্যবস্থাপনা',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('account_deletion_requests')
                      .doc(user.uid)
                      .snapshots(),
                  builder: (context, requestSnapshot) {
                    if (requestSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (requestSnapshot.hasError) {
                      return const Text(
                        'অনুরোধের অবস্থা দেখা যাচ্ছে না। পরে আবার চেষ্টা করুন।',
                        style: TextStyle(color: Colors.red),
                      );
                    }

                    final requestDoc = requestSnapshot.data;

                    if (requestDoc != null && requestDoc.exists) {
                      final data = requestDoc.data() ?? {};
                      final status =
                          data['status']?.toString() ?? 'pending';

                      return Card(
                        color: const Color(0xFFE8F5E9),
                        child: ListTile(
                          leading: const Icon(
                            Icons.info_outline,
                            color: green,
                          ),
                          title: const Text(
                            'অ্যাকাউন্ট মুছে ফেলার অনুরোধ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(_deletionStatusText(status)),
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'আপনি চাইলে অ্যাকাউন্ট মুছে ফেলার অনুরোধ পাঠাতে পারেন। অ্যাডমিন যাচাই করে ম্যানুয়ালি ব্যবস্থা নেবেন।',
                          style: TextStyle(
                            color: Colors.black54,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _sendingDeletionRequest
                              ? null
                              : () => _requestAccountDeletion(user),
                          icon: _sendingDeletionRequest
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                          label: Text(
                            _sendingDeletionRequest
                                ? 'অনুরোধ পাঠানো হচ্ছে...'
                                : 'অ্যাকাউন্ট মুছে ফেলার অনুরোধ',
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                },
                icon: const Icon(Icons.logout),
                label: const Text('লগআউট'),
              ),
            ],
          );
        },
      ),
    );
  }
}
