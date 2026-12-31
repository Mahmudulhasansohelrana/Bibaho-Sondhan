import 'pages/support_chat_page.dart';
import 'pages/feedback_page.dart';
import 'pages/activities_page.dart';
import 'pages/template_crop_icon.dart';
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
import 'services/app_update_service.dart';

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
import 'pages/notification_inbox_page.dart';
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
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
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
          height: 64,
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

  void _openNotifications(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationInboxPage()),
    );
  }

  void _openTab(int index) => onNavigate?.call(index);

  Widget _shortcut({
    required IconData icon,
    String? imagePath,
    Rect? templateSourceRect,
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
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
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
                child: imagePath != null
                    ? Image.asset(imagePath, fit: BoxFit.cover)
                    : templateSourceRect != null
                        ? TemplateCropIcon(sourceRect: templateSourceRect)
                        : Icon(icon, color: Colors.white, size: 29),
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
    // The uploaded artwork is a full homepage mockup. Show only its
    // upper banner here; the real Flutter shortcuts and navigation remain
    // separate, interactive widgets below.
    return LayoutBuilder(
      builder: (context, constraints) {
        final bannerHeight = constraints.maxWidth / 1.70;
        return SizedBox(
          width: double.infinity,
          height: bannerHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/file_000000007ba09211ab29c13edc79ed5d.png',
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.90),
                errorBuilder: (context, error, stackTrace) => Container(
                  color: const Color(0xFFE8F5E9),
                  alignment: Alignment.center,
                  child: const Text(
                    'বিবাহ সন্ধান',
                    style: TextStyle(
                      color: Color(0xFF087B36),
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              // The artwork contains decorative notification/settings icons.
              // Transparent hit areas keep these controls functional.
              Positioned(
                top: bannerHeight * 0.105,
                right: constraints.maxWidth * 0.145,
                width: constraints.maxWidth * 0.065,
                height: bannerHeight * 0.16,
                child: Semantics(
                  button: true,
                  label: 'নোটিফিকেশন',
                  child: Material(
                    color: Colors.transparent,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        InkWell(
                          onTap: () => _openNotifications(context),
                          borderRadius: BorderRadius.circular(24),
                          child: const SizedBox.expand(),
                        ),
                        Positioned(
                          top: -5,
                          right: -7,
                          child: StreamBuilder<int>(
                            stream: NotificationService.unreadCountStream(
                              FirebaseAuth.instance.currentUser?.uid,
                            ),
                            builder: (context, snapshot) {
                              final count = snapshot.data ?? 0;
                              if (count <= 0) return const SizedBox.shrink();
                              return Container(
                                constraints: const BoxConstraints(
                                  minWidth: 17,
                                  minHeight: 17,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  count > 99 ? '99+' : '$count',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: bannerHeight * 0.105,
                right: constraints.maxWidth * 0.035,
                width: constraints.maxWidth * 0.065,
                height: bannerHeight * 0.16,
                child: Semantics(
                  button: true,
                  label: 'সেটিংস',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _openTab(4),
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
              padding: const EdgeInsets.fromLTRB(9, 8, 9, 18),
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
                      icon: Icons.assignment_rounded,
                      templateSourceRect: const Rect.fromLTWH(120, 915, 220, 165),
                      title: 'বায়োডাটা জমা দিন',
                      onTap: () => _openTab(2),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _shortcut(
                      icon: Icons.menu_book_rounded,
                      templateSourceRect: const Rect.fromLTWH(515, 915, 245, 165),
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
                  const SizedBox(height: 9),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD8B65B), width: 1.2),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.menu_book_rounded,
                              color: Color(0xFF8A6818), size: 24),
                            SizedBox(width: 8),
                            Text('হাদীস',
                              style: TextStyle(
                                color: Color(0xFF654B0D),
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              )),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          'হে যুবসমাজ! তোমাদের মধ্যে যে বিবাহের সামর্থ্য রাখে, সে যেন বিবাহ করে। কারণ তা দৃষ্টিকে সংযত রাখে এবং লজ্জাস্থানকে হেফাজত করে।',
                          textAlign: TextAlign.justify,
                          style: TextStyle(
                            color: Color(0xFF352B18),
                            fontSize: 13,
                            height: 1.55,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 9),
                        Divider(height: 1, color: Color(0xFFE7D9B5)),
                        SizedBox(height: 8),
                        Text(
                          'সূত্র: সহিহ বুখারি — ৫০৬৬  |  সহিহ মুসলিম — ১৪০০',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF765611),
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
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
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF087B36),
                              fontSize: 15, height: 1.12, fontWeight: FontWeight.w900)),
                          SizedBox(height: 2),
                          Text('শুধু মুসলিমদের জন্য, হালাল সম্পর্ক গড়ার উদ্যোগ',
                            maxLines: 2,
                            textAlign: TextAlign.center,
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
  bool _checkingUpdate = false;
  String? _updateMessage;
  String? _latestVersion;
  Uri? _releaseUrl;
  bool _updateAvailable = false;

  Future<void> _checkForUpdate() async {
    setState(() {
      _checkingUpdate = true;
      _updateMessage = null;
      _latestVersion = null;
      _releaseUrl = null;
      _updateAvailable = false;
    });
    try {
      final result = await AppUpdateService().checkForUpdate();
      if (!mounted) return;
      setState(() {
        _latestVersion = result.latestVersion;
        _releaseUrl = result.releaseUrl;
        _updateAvailable = result.updateAvailable;
        _updateMessage = result.updateAvailable
            ? 'নতুন সংস্করণ ${result.latestVersion} পাওয়া গেছে।'
            : 'আপনার অ্যাপটি সর্বশেষ সংস্করণে আছে।';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _updateMessage = 'আপডেটের তথ্য পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।');
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _openUpdate() async {
    final url = _releaseUrl;
    if (url == null) return;
    final opened = await AppUpdateService.openRelease(url);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('আপডেট পেজ খোলা যায়নি।')),
      );
    }
  }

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
    const appLink = AppUpdateService.appShareLink;
    const shareText =
        "বিবাহ সন্ধান' হালাল পন্থায় নতুন সম্পর্কের সন্ধানে।\n\n"
        'অ্যাপ ডাউনলোড করুন:\n'
        '$appLink';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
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
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.system_update_alt, color: green),
                          SizedBox(width: 8),
                          Text('অ্যাপ আপডেট', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'নতুন সুবিধা বা পরিবর্তন পেতে আপডেট পরীক্ষা করুন। অ্যাপ আপডেট করলে আপনার সদস্য অ্যাকাউন্ট ও সংরক্ষিত তথ্য অক্ষত থাকবে।',
                        style: TextStyle(color: Colors.black54, height: 1.4),
                      ),
                      if (_updateMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(_updateMessage!, style: TextStyle(
                          color: _updateAvailable ? green : Colors.black87,
                          fontWeight: FontWeight.w600,
                        )),
                      ],
                      const SizedBox(height: 8),
                      if (_updateAvailable && _releaseUrl != null)
                        FilledButton.icon(
                          onPressed: _openUpdate,
                          icon: const Icon(Icons.download),
                          label: Text('সংস্করণ ${_latestVersion ?? ''} আপডেট করুন'),
                        ),
                      OutlinedButton.icon(
                        onPressed: _checkingUpdate ? null : _checkForUpdate,
                        icon: _checkingUpdate
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.refresh),
                        label: Text(_checkingUpdate ? 'পরীক্ষা হচ্ছে...' : 'আপডেট পরীক্ষা করুন'),
                      ),
                    ],
                  ),
                ),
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