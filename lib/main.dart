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
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('settings')
          .doc('homepage_template')
          .snapshots(),
      builder: (context, templateSnapshot) {
        final templateUrl =
            templateSnapshot.data?.data()?['imageUrl']?.toString();
        final hasTemplate = templateUrl != null && templateUrl.isNotEmpty;

        final pages = [
          HomePage(
            templateUrl: hasTemplate ? templateUrl : null,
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
            bottomNavigationBar: index == 0 && hasTemplate
                ? null
                : NavigationBar(
                    selectedIndex: index,
                    onDestinationSelected: (v) {
                      setState(() => index = v);
                    },
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        label: 'হোম',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.search),
                        label: 'খুঁজুন',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.post_add),
                        label: 'বায়োডাটা',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.favorite_border),
                        label: 'পছন্দ',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline),
                        label: 'প্রোফাইল',
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class HomePage extends StatelessWidget {
  final String? templateUrl;
  final ValueChanged<int>? onNavigate;

  const HomePage({
    super.key,
    this.templateUrl,
    this.onNavigate,
  });

  Future<void> _showNotificationToken(BuildContext context) async {
    try {
      final token = await NotificationService.getToken();
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('নোটিফিকেশন টেস্ট'),
          content: SelectableText(
            token == null || token.isEmpty
                ? 'FCM টোকেন পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।'
                : 'Firebase Console-এ পরীক্ষামূলক নোটিফিকেশন পাঠাতে এই টোকেন ব্যবহার করুন:\n\n$token',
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
                    const SnackBar(content: Text('FCM টোকেন কপি হয়েছে')),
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
        SnackBar(content: Text('টোকেন পাওয়া যায়নি: $e')),
      );
    }
  }

  Future<void> _shareApp(BuildContext context) async {
    const message = 'বিবাহ সন্ধান — হালাল পন্থায় নতুন সম্পর্কের সন্ধানে।\nhttps://tinyurl.com/4rau5xju';
    try {
      await SharePlus.instance.share(ShareParams(text: message));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('শেয়ার করা যায়নি: $e')),
      );
    }
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(
            fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF174B38),
          )),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _searchButton({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String gender,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FirebaseSearchPage(initialGender: gender),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 29),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 2, textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 3),
                      Text(subtitle, maxLines: 2, textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 9, height: 1.15)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoCard(
    IconData icon,
    String title,
    String subtitle,
    Color color, {
    VoidCallback? onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withOpacity(0.8)),
          ),
          child: Column(
            children: [
              Icon(icon, color: green, size: 23),
              const SizedBox(height: 6),
              Text(title, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF173D31))),
              const SizedBox(height: 3),
              Text(subtitle, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 8, height: 1.1, color: Colors.black87)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _uploadedTemplate(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final imageHeight = width * (1280 / 1150);

    Widget hotspot({
      required double left,
      required double top,
      required double widthFactor,
      required double heightFactor,
      required VoidCallback onTap,
    }) {
      return Positioned(
        left: width * left,
        top: imageHeight * top,
        width: width * widthFactor,
        height: imageHeight * heightFactor,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: green.withOpacity(0.12),
            highlightColor: green.withOpacity(0.06),
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        SizedBox(
          width: width,
          height: imageHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                templateUrl!,
                width: width,
                height: imageHeight,
                fit: BoxFit.fill,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFFF7FAF7),
                  alignment: Alignment.center,
                  child: const Text('হোমপেজ টেমপ্লেট লোড করা যায়নি।'),
                ),
              ),
              // Tap areas follow the approved full-screen template layout.
              hotspot(
                left: 0.83, top: 0.055, widthFactor: 0.08, heightFactor: 0.055,
                onTap: () => _showNotificationToken(context),
              ),
              hotspot(
                left: 0.93, top: 0.055, widthFactor: 0.06, heightFactor: 0.055,
                onTap: () => _shareApp(context),
              ),
              hotspot(
                left: 0.04, top: 0.36, widthFactor: 0.45, heightFactor: 0.105,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্র'),
                )),
              ),
              hotspot(
                left: 0.52, top: 0.36, widthFactor: 0.44, heightFactor: 0.105,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্রী'),
                )),
              ),
              hotspot(
                left: 0.04, top: 0.47, widthFactor: 0.92, heightFactor: 0.105,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const BiodataFormPage(),
                )),
              ),
              hotspot(
                left: 0.04, top: 0.58, widthFactor: 0.92, heightFactor: 0.12,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const ActivitiesInfoLandingPage(),
                )),
              ),
              hotspot(
                left: 0.04, top: 0.72, widthFactor: 0.21, heightFactor: 0.105,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const ActivitiesInfoLandingPage(),
                )),
              ),
              hotspot(
                left: 0.27, top: 0.72, widthFactor: 0.22, heightFactor: 0.105,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const FirebaseSearchPage(),
                )),
              ),
              hotspot(
                left: 0.51, top: 0.72, widthFactor: 0.22, heightFactor: 0.105,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const ActivitiesInfoLandingPage(),
                )),
              ),
              Positioned(
                left: width * 0.75,
                top: imageHeight * 0.72,
                width: width * 0.21,
                height: imageHeight * 0.105,
                child: Material(
                  color: const Color(0xFFEDE7FA),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const SupportChatPage(),
                    )),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3, vertical: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.volunteer_activism_rounded,
                            color: green, size: 24),
                          SizedBox(height: 3),
                          Text('মানবিক সেবা',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF173D31))),
                          Text('সমাজকল্যাণ',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 8,
                              color: Colors.black87)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Five bottom navigation targets are part of the uploaded design.
              hotspot(
                left: 0.04, top: 0.91, widthFactor: 0.17, heightFactor: 0.085,
                onTap: () => onNavigate?.call(0),
              ),
              hotspot(
                left: 0.23, top: 0.91, widthFactor: 0.16, heightFactor: 0.085,
                onTap: () => onNavigate?.call(1),
              ),
              hotspot(
                left: 0.41, top: 0.91, widthFactor: 0.18, heightFactor: 0.085,
                onTap: () => onNavigate?.call(2),
              ),
              hotspot(
                left: 0.62, top: 0.91, widthFactor: 0.16, heightFactor: 0.085,
                onTap: () => onNavigate?.call(3),
              ),
              hotspot(
                left: 0.81, top: 0.91, widthFactor: 0.16, heightFactor: 0.085,
                onTap: () => onNavigate?.call(4),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(12, 16, 12, 8),
          child: Text(
            'আমাদের কার্যক্রম',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF174B38),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: ActivitiesSection(),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF7FAF7),
    appBar: templateUrl != null && templateUrl!.isNotEmpty
        ? null
        : AppBar(
      elevation: 0,
      toolbarHeight: 76,
      titleSpacing: 8,
      title: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
            clipBehavior: Clip.antiAlias,
            child: Image.asset('app_logo.jpg', fit: BoxFit.cover),
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('বিবাহ সন্ধান', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24)), 
                Text('হালাল পন্থায় নতুন সম্পর্কের সন্ধানে',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFFFFE77A), fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'নোটিফিকেশন',
          icon: const Icon(Icons.notifications_none_rounded, size: 27),
          onPressed: () => _showNotificationToken(context),
        ),
        PopupMenuButton<String>(
          tooltip: 'আরও অপশন',
          onSelected: (value) {
            if (value == 'share') _shareApp(context);
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'share', child: Row(children: [
              Icon(Icons.share_rounded, size: 20),
              SizedBox(width: 10),
              Text('অ্যাপ শেয়ার করুন'),
            ])),
          ],
        ),
      ],
    ),
    body: templateUrl != null && templateUrl!.isNotEmpty
        ? _uploadedTemplate(context)
        : ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 22),
      children: [
        // Main promotional banner
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFF9E9), Color(0xFFE5F5E9)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD8E9D9), width: 1.2),
            boxShadow: [BoxShadow(color: green.withOpacity(0.09), blurRadius: 12, offset: const Offset(0, 5))],
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: 105,
            child: Stack(
              children: [
                Positioned(
                  right: -18, top: -25,
                  child: Icon(Icons.mosque_rounded, size: 150, color: green.withOpacity(0.08)),
                ),
                Positioned(
                  left: 3, bottom: 0, top: 0, width: 145,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Image.asset(
                          'assets/bibaho_groom_avatar_final.png',
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                          errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 90, color: green),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Image.asset(
                          'assets/bibaho_bride_avatar_final.png',
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                          errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 90, color: green),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 143, right: 5, top: 2, bottom: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('আপনার', style: TextStyle(
                        color: Color(0xFF087B56), fontSize: 22, fontWeight: FontWeight.w900)),
                      const Text('জীবনসঙ্গী', textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFFD51F2A), fontSize: 24, height: 1.0, fontWeight: FontWeight.w900)),
                      const Text('খুঁজুন', style: TextStyle(
                        color: Color(0xFF087B56), fontSize: 25, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 5),
                      Container(height: 3, width: 78, decoration: BoxDecoration(
                        color: const Color(0xFFE9BD3E), borderRadius: BorderRadius.circular(10))),
                      const SizedBox(height: 7),
                      const Text('বিশ্বাস • সম্মান • হালাল বন্ধন',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: Color(0xFF315B48))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Search shortcuts
        Row(
          children: [
            _searchButton(context: context, title: 'পাত্র খুঁজুন',
              subtitle: 'যোগ্য পাত্রের সন্ধান পান', gender: 'পাত্র',
              color: const Color(0xFF07934F), icon: Icons.person_search_rounded),
            const SizedBox(width: 10),
            _searchButton(context: context, title: 'পাত্রী খুঁজুন',
              subtitle: 'যোগ্য পাত্রীর সন্ধান পান', gender: 'পাত্রী',
              color: const Color(0xFFE91E78), icon: Icons.manage_search_rounded),
          ],
        ),
        const SizedBox(height: 11),

        // Biodata submission banner
        Material(
          color: const Color(0xFFFFF8E7),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BiodataFormPage()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE8D69F), width: 1.2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.edit_note_rounded, color: green, size: 36),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('নিজের বায়োডাটা জমা দিন',
                          style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF174B38), fontSize: 15)),
                        SizedBox(height: 3),
                        Text('আপনার বায়োডাটা দিয়ে অন্যদের সাথে পরিচিত হন',
                          style: TextStyle(fontSize: 9, color: Colors.black87)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(12)),
                    child: const Row(
                      children: [
                        Text('জমা দিন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                        SizedBox(width: 3),
                        Icon(Icons.chevron_right, color: Colors.white, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 13),

        // Hadith banner styled after the approved reference
        Container(
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFEFCB), Color(0xFFFFF9E8), Color(0xFFFFEFCB)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFDDBB58), width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: Color(0xFF98702A), size: 42),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 3),
                      decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(18)),
                      child: const Text('হাদিস শরিফ',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                    const SizedBox(height: 4),
                    const Text('“নিকাহই আমার সুন্নাত; যে আমার সুন্নাতকে অনুসরণ করবে, সে আমার অন্তর্ভুক্ত।”',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(color: Color(0xFF174B38), fontSize: 10, height: 1.15, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    const Text('(সহিহ বুখারি: ৫০৬৬, সহিহ মুসলিম: ১৪০০)',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF59451F), fontSize: 8, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.lightbulb_outline, color: Color(0xFF98702A), size: 27),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Trust and service highlights
        Row(
          children: [
            Expanded(child: _infoCard(Icons.lock_rounded, 'নিরাপদ', 'ও নির্ভরযোগ্য', const Color(0xFFFFF0D5))),
            const SizedBox(width: 7),
            Expanded(child: _infoCard(Icons.groups_rounded, 'শুধু মুসলিম', 'প্রোফাইল', const Color(0xFFF8E5F4))),
            const SizedBox(width: 7),
            Expanded(child: _infoCard(Icons.verified_rounded, 'অ্যাডমিনের', 'অনুমোদন সাপেক্ষে', const Color(0xFFE2F4FA))),
            const SizedBox(width: 7),
            Expanded(child: _infoCard(
              Icons.volunteer_activism_rounded,
              'মানবিক সেবা',
              'সমাজকল্যাণ',
              const Color(0xFFEDE7FA),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ActivitiesInfoLandingPage()),
              ),
            )),
          ],
        ),
        const SizedBox(height: 13),

        // Our activities - restore the four agreed feature menus
        const SizedBox(height: 18),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'আমাদের কার্যক্রম',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF174B38),
            ),
          ),
        ),
        const SizedBox(height: 9),
        const ActivitiesSection(),
        const SizedBox(height: 13),

        // Humanitarian note
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E8),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFEAD9AE)),
          ),
          child: const Row(
            children: [
              Icon(Icons.volunteer_activism_rounded, color: Color(0xFF98702A), size: 27),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'হাদীয়া থেকে একটি অংশ দরিদ্র মানবতার কল্যাণে ব্যয় করা হবে, ইনশাআল্লাহ।',
                  style: TextStyle(fontSize: 11, height: 1.45, color: Color(0xFF654F2B), fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Area and privacy strip - two columns as in the reference
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F8F2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFD4E8D9)),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on_rounded, color: green, size: 28),
              const SizedBox(width: 6),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('আমাদের কার্যক্রমের এলাকা',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF174B38), fontSize: 10)),
                    SizedBox(height: 2),
                    Text('রাজশাহী, নাটোর, গোদাগাড়ী, চাঁপাইনবাবগঞ্জসহ সারা দেশে',
                      style: TextStyle(fontSize: 8, height: 1.15, color: Colors.black87)),
                  ],
                ),
              ),
              Container(width: 1, height: 39, color: green.withOpacity(0.35)),
              const SizedBox(width: 7),
              const Icon(Icons.shield_rounded, color: green, size: 27),
              const SizedBox(width: 5),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('আপনার নিরাপত্তা আমাদের অগ্রাধিকার',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF174B38), fontSize: 9)),
                    SizedBox(height: 2),
                    Text('আপনার তথ্য সুরক্ষিত ও গোপন রাখা হবে।',
                      style: TextStyle(fontSize: 8, height: 1.15, color: Colors.black87)),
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
