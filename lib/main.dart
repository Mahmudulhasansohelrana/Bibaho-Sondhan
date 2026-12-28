import 'dart:convert';
import 'pages/support_chat_page.dart';
import 'pages/feedback_page.dart';
import 'pages/activities_page.dart';
import 'pages/islamic_library_page.dart';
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
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF006B2C),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF006B2C),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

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
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
                (states) => TextStyle(
                  color: states.contains(WidgetState.selected)
                      ? const Color(0xFFFFE43B)
                      : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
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
    String? imagePath,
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
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF55C88A), width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: Color(0xFF078B3D),
                  shape: BoxShape.circle,
                ),
                clipBehavior: Clip.antiAlias,
                child: imagePath == null
                    ? Icon(icon, color: Colors.white, size: 29)
                    : Image.asset(imagePath, fit: BoxFit.cover),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF101010),
                    fontSize: 14,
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
      height: 282,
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
            height: 207,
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
                const Text(
                  'বাল্য বিবাহ ও',
                  maxLines: 1,
                  style: TextStyle(color: Color(0xFF087B36),
                    fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const Text(
                  'যৌতুক মুক্ত সমাজ গড়ুন',
                  maxLines: 2,
                  style: TextStyle(color: Color(0xFFC9232B),
                    fontSize: 18, height: 1.1, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF087B36),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Text(
                    'হারাম সম্পর্ক পরিহার করুন।\nহালাল উপায়ে বিয়ে করুন।',
                    maxLines: 2,
                    style: TextStyle(color: Colors.white, fontSize: 11,
                      height: 1.15, fontWeight: FontWeight.w900),
                  ),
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
                      icon: Icons.person_rounded,
                      imagePath: 'assets/bibaho_groom_avatar_final.png',
                      title: 'পাত্র খুঁজুন',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্র'),
                        ),
                      ),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _shortcut(
                      icon: Icons.person_outline_rounded,
                      imagePath: 'assets/bibaho_bride_avatar_final.png',
                      title: 'পাত্রী খুঁজুন',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্রী'),
                        ),
                      ),
                    )),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: _shortcut(
                      icon: Icons.post_add_rounded,
                      title: 'বায়োডাটা জমা দিন',
                      onTap: () => _openTab(2),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _shortcut(
                      icon: Icons.menu_book_rounded,
                      title: 'ইসলামী বই ও আমল',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const IslamicLibraryPage(),
                        ),
                      ),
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
                  const SizedBox(height: 9),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2B84B)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.volunteer_activism_rounded,
                          color: Color(0xFF987018), size: 30),
                        SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'হাদীয়ার একটি অংশ দরিদ্র মানবতার কল্যাণে ব্যয় করা হবে, ইনশাআল্লাহ।',
                            style: TextStyle(
                              color: Color(0xFF5C4715),
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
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
