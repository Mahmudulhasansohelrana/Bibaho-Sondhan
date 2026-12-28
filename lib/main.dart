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
    if (!mounted) return;
    setState(() => index = 5);
  }

  @override
  void dispose() {
    PaymentMenuPage.selectedRequest.removeListener(_handlePaymentNavigation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const FirebaseSearchPage(),
      const BiodataFormPage(),
      const FavoritesPage(),
      const ProfilePage(),
      const PaymentMenuPage(),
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
        bottomNavigationBar: NavigationBar(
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
            NavigationDestination(
              icon: Icon(Icons.payment),
              label: 'পেমেন্ট',
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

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

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF173D31))),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _commitmentCard(IconData icon, String title, String detail) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE3EEE8)),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFE8F4ED),
              child: Icon(icon, color: green, size: 23),
            ),
            const SizedBox(height: 9),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            Text(detail, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, height: 1.35, color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF6FAF7),
        appBar: AppBar(
          elevation: 0,
          titleSpacing: 16,
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11)),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('app_logo.jpg', fit: BoxFit.cover),
              ),
              const SizedBox(width: 9),
              const Text('বিবাহ সন্ধান', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'নোটিফিকেশন টেস্ট',
              icon: const Icon(Icons.notifications_none),
              onPressed: () => _showNotificationToken(context),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF087B56), Color(0xFF075C43)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: green.withOpacity(0.16), blurRadius: 18, offset: const Offset(0, 8)),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -22,
                    top: -28,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.10), width: 18),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(30)),
                        child: const Text('হালাল উপায়ে জীবনসঙ্গী খুঁজুন', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        'আপনার জীবনসঙ্গী\nখুঁজুন',
                        style: TextStyle(color: Colors.white, fontSize: 27, height: 1.2, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'বিশ্বাস, সম্মান ও পারিবারিক বন্ধনে\nনতুন পথচলার সুন্দর সূচনা।',
                        style: TextStyle(color: Color(0xFFE1F1E9), height: 1.5, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.verified_user_outlined, color: Color(0xFFD5F0DF), size: 17),
                          const SizedBox(width: 6),
                          const Text('শুধু মুসলিম পাত্র-পাত্রীর জন্য', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                            child: const Row(
                              children: [
                                Icon(Icons.search, color: green, size: 18),
                                SizedBox(width: 6),
                                Text('জীবনসঙ্গী খুঁজুন', style: TextStyle(color: green, fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.favorite_border, color: Color(0xFFD9F0E2), size: 23),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEAD7A5)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.volunteer_activism,
                      color: Color(0xFF98702A), size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'মানবতার কল্যাণে আমাদের উদ্যোগ',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF72521C),
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'বিবাহ সন্ধান থেকে প্রাপ্ত হাদীয়ার একটি অংশ দরিদ্র ও অসহায় মানুষের কল্যাণে ব্যয় করা হবে, ইনশাআল্লাহ।',
                          style: TextStyle(
                            height: 1.55,
                            fontSize: 12,
                            color: Color(0xFF654F2B),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'আপনার সহযোগিতা হতে পারে অসহায় মানুষের মুখে হাসি ফোটানোর একটি মাধ্যম।',
                          style: TextStyle(
                            height: 1.45,
                            fontSize: 11,
                            color: Color(0xFF806A43),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _sectionTitle('আপনি কাকে খুঁজছেন?', 'আপনার পছন্দ অনুযায়ী বায়োডাটা দেখুন'),
            Row(
              children: [
                Expanded(
                  child: _HomeTile(
                    icon: Icons.person_search_rounded,
                    title: 'পাত্র খুঁজুন',
                    subtitle: 'ছেলেদের বায়োডাটা',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্র')),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HomeTile(
                    icon: Icons.people_alt_outlined,
                    title: 'পাত্রী খুঁজুন',
                    subtitle: 'মেয়েদের বায়োডাটা',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্রী')),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BiodataFormPage()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2EEE7))),
                  child: const Row(
                    children: [
                      CircleAvatar(backgroundColor: Color(0xFFE6F3EB), child: Icon(Icons.edit_document, color: green)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('নিজের বায়োডাটা জমা দিন', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173D31))),
                            SizedBox(height: 3),
                            Text('আপনার তথ্য দিয়ে প্রোফাইল তৈরি করুন', style: TextStyle(fontSize: 11, color: Colors.black54)),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios, size: 16, color: green),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _sectionTitle('আমাদের কার্যক্রম', 'প্রয়োজনীয় তথ্য, পরামর্শ ও সহায়তা'),
            const ActivitiesSection(),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(color: const Color(0xFFEAF5EE), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD9EBDD))),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.volunteer_activism, color: green),
                      SizedBox(width: 8),
                      Text('আমাদের সচেতনতার বার্তা', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF174B38), fontSize: 16)),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text('বাল্যবিবাহকে না বলি! 🚫\nযৌতুককে না বলি! 🚫\nহারাম পন্থা নয়—হালাল উপায়ে বিয়ে করুন। ✅', style: TextStyle(height: 1.7, fontWeight: FontWeight.w600, color: Color(0xFF315B48))),
                  Divider(height: 24),
                  Text(
                    'يَا مَعْشَرَ الشَّبَابِ، مَنِ اسْتَطَاعَ مِنْكُمُ الْبَاءَةَ فَلْيَتَزَوَّجْ',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(fontSize: 18, height: 1.8, color: Color(0xFF174B38)),
                  ),
                  SizedBox(height: 8),
                  Text('হে যুবসমাজ! তোমাদের মধ্যে যে বিবাহের সামর্থ্য রাখে, সে যেন বিবাহ করে। কেননা এটি দৃষ্টিকে সংযত রাখে এবং লজ্জাস্থানকে হেফাজত করে।', style: TextStyle(height: 1.6, color: Color(0xFF315B48), fontSize: 12)),
                  SizedBox(height: 6),
                  Text('(সহিহ বুখারি: ৫০৬৬, সহিহ মুসলিম: ১৪০০)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: green)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _sectionTitle('প্রাথমিক কার্যক্রমের এলাকা', 'জেলাভিত্তিক বায়োডাটা কার্যক্রম'),
            Wrap(
              spacing: 7,
              runSpacing: 2,
              children: districts.map((d) => Chip(
                avatar: const Icon(Icons.location_on_outlined, size: 15, color: green),
                label: Text(d, style: const TextStyle(fontSize: 11)),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFE0EBE4)),
                visualDensity: VisualDensity.compact,
              )).toList(),
            ),
            const SizedBox(height: 14),
            const SizedBox(height: 14),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.privacy_tip_outlined, color: green, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'নিরাপত্তা: বায়োডাটা অ্যাডমিন যাচাইয়ের পর প্রকাশ হবে। যোগাযোগের তথ্য গোপন থাকবে এবং সম্মতি ছাড়া প্রকাশ করা হবে না।',
                    style: TextStyle(color: Colors.black54, height: 1.5, fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _HomeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HomeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2EEE7)),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: const Color(0xFFE7F3EC),
                  child: Icon(icon, color: green, size: 27),
                ),
                const SizedBox(height: 10),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173D31))),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 10, color: Colors.black54)),
              ],
            ),
          ),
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
        'https://github.com/Mahmudulhasansohelrana/Bibaho-Sondhan/releases/latest/download/app-release.apk';

    const shareText =
        'বিবাহ সন্ধান — হালাল পন্থায় নতুন সম্পর্কের সন্ধানে।\n'
        'বাল্যবিবাহকে না বলি, যৌতুককে না বলি।\n\n'
        'অ্যাপটি ডাউনলোড করুন:\n$appLink';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'বিবাহ সন্ধান অ্যাপ',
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
