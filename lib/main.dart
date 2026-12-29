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
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          height: 86,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDCECE1)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x100B5634),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F6EC),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFCBE8D3)),
                ),
                clipBehavior: Clip.antiAlias,
                child: imagePath == null
                    ? Icon(icon, color: const Color(0xFF087B56), size: 28)
                    : Image.asset(imagePath, fit: BoxFit.cover),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.start,
                  style: const TextStyle(
                    color: Color(0xFF183A2A),
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Color(0xFF70A985),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final compact = width < 380;
    final heroHeight = compact ? 358.0 : 346.0;

    return SizedBox(
      height: heroHeight,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFFDF2), Color(0xFFEAF8E9), Color(0xFFDDF1E2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Positioned(
            right: -34,
            top: 105,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x2271A982), width: 1.4),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            width: width * .59,
            height: compact ? 226 : 238,
            child: Image.asset(
              'assets/bibaho_couple_illustration.jpg',
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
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
                padding: const EdgeInsets.fromLTRB(14, 7, 7, 30),
                child: Row(
                  children: [
                    Container(
                      width: 47,
                      height: 47,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 7,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset('app_logo.jpg', fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'বিবাহ সন্ধান',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: compact ? 20 : 22,
                                height: 1.1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'হালাল সম্পর্কের সেতুবন্ধন',
                              maxLines: 1,
                              style: TextStyle(
                                color: Color(0xFFE7F6E9),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 38, height: 42),
                      tooltip: 'নোটিফিকেশন',
                      onPressed: () => _showNotificationToken(context),
                      icon: const Icon(Icons.notifications_rounded,
                        color: Colors.white, size: 25),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 38, height: 42),
                      tooltip: 'সেটিংস',
                      onPressed: () => _openTab(4),
                      icon: const Icon(Icons.settings_rounded,
                        color: Colors.white, size: 25),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 15,
            top: 139,
            width: width * (compact ? .47 : .46),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'আপনার জীবন সঙ্গী খুঁজুন।',
                  maxLines: 3,
                  style: TextStyle(
                    color: const Color(0xFF075F3B),
                    fontSize: compact ? 21 : 23,
                    height: 1.15,
                    letterSpacing: .1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF087B56), Color(0xFF075B3D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFB8DDBF)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26065B2B),
                        blurRadius: 9,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    'হারাম সম্পর্ক পরিহার করুন।\nহালাল উপায়ে বিয়ে করুন।',
                    maxLines: 2,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 10 : 11,
                      height: 1.3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(9, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: const Color(0xF7FFFFFF),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: const Color(0xFFD6E8D8)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x16000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '“যে ব্যক্তি বিবাহ করতে সক্ষম, তার উচিত বিবাহ করা।”',
                        style: TextStyle(
                          color: const Color(0xFF26372C),
                          fontSize: compact ? 9 : 10,
                          height: 1.32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        '— সহীহ বুখারী: ৫০৬৬',
                        style: TextStyle(
                          color: Color(0xFF087B56),
                          fontSize: 8,
                          height: 1.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Text(
                        '   সহীহ মুসলিম: ১৪০০',
                        style: TextStyle(
                          color: Color(0xFF087B56),
                          fontSize: 8,
                          height: 1.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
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
      backgroundColor: const Color(0xFFF3F8F4),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _hero(context)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 13, 12, 20),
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
                    const SizedBox(width: 10),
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
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _shortcut(
                      icon: Icons.post_add_rounded,
                      title: 'বায়োডাটা জমা দিন',
                      onTap: () => _openTab(2),
                    )),
                    const SizedBox(width: 10),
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
                  const SizedBox(height: 16),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(21),
                      border: Border.all(color: const Color(0xFFD9EADF)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x100B5634),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF0B865B), Color(0xFF075B3D)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                        child: const Row(children: [
                          Icon(Icons.campaign_rounded, color: Color(0xFFFFE9A6), size: 25),
                          SizedBox(width: 9),
                          Text('আমাদের কার্যক্রম',
                            style: TextStyle(color: Colors.white, fontSize: 18,
                              fontWeight: FontWeight.w900)),
                        ]),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(7, 9, 7, 9),
                        child: ActivitiesSection(),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 13),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF9E9), Color(0xFFFFF1CD)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: const Color(0xFFE8CD83)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x10000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(Icons.volunteer_activism_rounded,
                          color: Color(0xFF987018), size: 32),
                        SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'হাদীয়ার একটি অংশ দরিদ্র মানবতার কল্যাণে ব্যয় করা হবে, ইনশাআল্লাহ।',
                            style: TextStyle(
                              color: Color(0xFF5C4715),
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE8F8EB), Color(0xFFD5F0DC)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: const Color(0xFFB8DFC2)),
                    ),
                    child: const Row(children: [
                      Icon(Icons.verified_user_rounded,
                        color: Color(0xFF087B56), size: 42),
                      SizedBox(width: 10),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('নিরাপদ ও বিশ্বাসযোগ্য প্ল্যাটফর্ম',
                            maxLines: 2,
                            style: TextStyle(color: Color(0xFF075F3B),
                              fontSize: 14, height: 1.2, fontWeight: FontWeight.w900)),
                          SizedBox(height: 4),
                          Text('শুধু মুসলিমদের জন্য, হালাল সম্পর্ক গড়ার উদ্যোগ',
                            maxLines: 2,
                            style: TextStyle(color: Color(0xFF294A36),
                              fontSize: 11, height: 1.25, fontWeight: FontWeight.w700)),
                        ],
                      )),
                      SizedBox(width: 7),
                      Icon(Icons.mosque_rounded,
                        color: Color(0xFF087B56), size: 36),
                    ]),
                  ),
                  const SizedBox(height: 12),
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
