
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/biodata_service.dart';
import 'pages/auth_page.dart';
import 'pages/admin_page.dart';
import 'pages/search_page.dart';
import 'pages/favorites_page.dart';
import 'pages/my_biodata_page.dart';
import 'pages/contact_requests_page.dart';
import 'pages/sent_contact_requests_page.dart';
import 'pages/blocked_users_page.dart';
import 'services/private_contact_service.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const BibahoSondhanApp());
}

const green = Color(0xFF087B56);
const districts = ['রাজশাহী', 'চাঁপাইনবাবগঞ্জ', 'নওগাঁ'];
const upazilas = {
  'রাজশাহী': ['বাগমারা', 'বাঘা', 'চারঘাট', 'দুর্গাপুর', 'গোদাগাড়ী', 'মোহনপুর', 'পবা', 'পুঠিয়া', 'তানোর'],
  'চাঁপাইনবাবগঞ্জ': ['চাঁপাইনবাবগঞ্জ সদর', 'গোমস্তাপুর', 'নাচোল', 'ভোলাহাট', 'শিবগঞ্জ'],
  'নওগাঁ': ['নওগাঁ সদর', 'আত্রাই', 'বদলগাছী', 'ধামইরহাট', 'মান্দা', 'মহাদেবপুর', 'নিয়ামতপুর', 'পত্নীতলা', 'পোরশা', 'রাণীনগর', 'সাপাহার'],
};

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
          backgroundColor: green, foregroundColor: Colors.white,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true, fillColor: Colors.white,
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
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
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
          ],
        ),
      ),
    );
  }
}


class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('বিবাহ সন্ধান'), actions: const [
      Padding(padding: EdgeInsets.only(right: 16), child: Icon(Icons.notifications_none))
    ]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(
            Icons.favorite,
            color: Colors.white,
            size: 34,
          ),
          SizedBox(height: 12),
          Text('আপনার জীবনসঙ্গী খুঁজুন', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('বিশ্বাস, সম্মান ও পারিবারিক বন্ধনে নতুন পথচলা।', style: TextStyle(color: Colors.white70)),
          SizedBox(height: 12),
          Text('শুধু মুসলিম পাত্র-পাত্রীর জন্য', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                 const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.volunteer_activism, color: green),
              title: const Text(
                'সচেতনতার বার্তা',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                '১৮ বছরের আগে বিয়ে নয়। বাল্যবিবাহকে না বলুন। সুন্দর দাম্পত্য জীবনের ভিত্তি হোক প্রাপ্তবয়স্কদের সম্মতি, পারস্পরিক শ্রদ্ধা ও বিশ্বাস।',
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 20),
      const Text('আপনি কাকে খুঁজছেন?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
  child: _HomeTile(
    icon: Icons.person_search,
    title: 'পাত্র খুঁজুন',
    subtitle: 'ছেলেদের বায়োডাটা',
    onTap: () {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্র'),
        ),
      );
    },
  ),
),
const SizedBox(width: 10),
Expanded(
  child: _HomeTile(
    icon: Icons.people_alt_outlined,
    title: 'পাত্রী খুঁজুন',
    subtitle: 'মেয়েদের বায়োডাটা',
    onTap: () {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const FirebaseSearchPage(initialGender: 'পাত্রী'),
        ),
      );
    },
  ),
),
]),
      const SizedBox(height: 12),
      Card(child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0xFFE1F2EA), child: Icon(Icons.edit_document, color: green)),
        title: const Text('নিজের বায়োডাটা জমা দিন', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text('প্রাথমিক তথ্য দিয়ে শুরু করুন'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BiodataFormPage())),
      )),
      const SizedBox(height: 16),
      const Text('প্রাথমিক কার্যক্রমের এলাকা', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: districts.map((d) => Chip(avatar: const Icon(Icons.location_on, size: 16), label: Text(d))).toList()),
      const SizedBox(height: 12),
      const Text('নিরাপত্তা: বায়োডাটা অ্যাডমিন যাচাইয়ের পর প্রকাশ হবে। যোগাযোগের তথ্য গোপন থাকবে এবং সম্মতি ছাড়া প্রকাশ করা হবে না.',
        style: TextStyle(color: Colors.black54, height: 1.5)),
    ]),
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
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Icon(icon, color: green, size: 34),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(subtitle, style: const TextStyle(
            fontSize: 11,
            color: Colors.black54,
          )),
        ]),
      ),
    ),
  );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}
class _SearchPageState extends State<SearchPage> {
  String gender = 'পাত্রী';
  String district = districts.first;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('পাত্র-পাত্রীর অনুসন্ধান')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('কাকে খুঁজছেন?', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'পাত্র', label: Text('পাত্র'), icon: Icon(Icons.person)),
          ButtonSegment(value: 'পাত্রী', label: Text('পাত্রী'), icon: Icon(Icons.person_outline)),
        ],
        selected: {gender}, onSelectionChanged: (v) => setState(() => gender = v.first),
      ),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(
        value: district, decoration: const InputDecoration(labelText: 'জেলা'),
        items: districts.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
        onChanged: (v) => setState(() => district = v!),
      ),
      const SizedBox(height: 16),
      const TextField(decoration: InputDecoration(labelText: 'বয়সের সীমা', hintText: 'যেমন: ২২–৩০')),
      const SizedBox(height: 12),
      const TextField(decoration: InputDecoration(labelText: 'শিক্ষাগত যোগ্যতা')),
      const SizedBox(height: 16),
      FilledButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('বাস্তব ডেটাবেজ সংযুক্ত হলে অনুমোদিত বায়োডাটা দেখানো হবে।'))),
        child: const Text('অনুসন্ধান করুন')),
      const SizedBox(height: 20),
      const Center(child: Column(children: [
        Icon(Icons.manage_search, size: 48, color: green),
        SizedBox(height: 8),
        Text('এখনো কোনো অনুমোদিত বায়োডাটা নেই'),
        Text('সদস্যদের বায়োডাটা অনুমোদিত হলে এখানে দেখা যাবে।', style: TextStyle(color: Colors.black54), textAlign: TextAlign.center),
      ])),
    ]),
  );
}

class BiodataFormPage extends StatefulWidget {
  const BiodataFormPage({super.key});
  @override
  State<BiodataFormPage> createState() => _BiodataFormPageState();
}
class _BiodataFormPageState extends State<BiodataFormPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final age = TextEditingController();
  final upazila = TextEditingController();
  final education = TextEditingController();
  final profession = TextEditingController();
  final phone = TextEditingController();
  String gender = 'পাত্র';
  String district = districts.first;
  String? selectedUpazila;
  String marital = 'অবিবাহিত';
  bool photoAdded = false;
  @override
  void dispose() {
    name.dispose();
age.dispose();
upazila.dispose();
education.dispose();
profession.dispose();
phone.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('বায়োডাটা তৈরি')),
    body: Form(key: formKey, child: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('প্রাথমিক পরিচিতি', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('সঠিক তথ্য দিন। ১৮ বছরের কম বয়সে নিবন্ধন করা যাবে না।', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 18),
      DropdownButtonFormField<String>(
        value: gender, decoration: const InputDecoration(labelText: 'বায়োডাটার ধরন'),
        items: ['পাত্র','পাত্রী'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => gender = v!),
      ),
      const SizedBox(height: 12),
      _field(name, 'পূর্ণ নাম', required: true),
      _field(age, 'বয়স (বছর)', required: true, number: true),
      DropdownButtonFormField<String>(
        value: district, decoration: const InputDecoration(labelText: 'জেলা'),
        items: districts.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() { district = v!; selectedUpazila = null; }),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: selectedUpazila, decoration: const InputDecoration(labelText: 'উপজেলা'),
        items: (upazilas[district] ?? []).map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => selectedUpazila = v),
        validator: (v) => v == null ? 'উপজেলা নির্বাচন করুন' : null,
      ),
      const SizedBox(height: 12),
      _field(education, 'শিক্ষাগত যোগ্যতা'),
      _field(profession, 'পেশা'),
      
_field(
  phone,
  'মোবাইল নম্বর',
  required: true,
  number: true,
),

      DropdownButtonFormField<String>(
        value: marital, decoration: const InputDecoration(labelText: 'বৈবাহিক অবস্থা'),
        items: ['অবিবাহিত','বিবাহিত','তালাকপ্রাপ্ত','বিধবা/বিপত্নীক'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => marital = v!),
      ),
      const SizedBox(height: 14),
      SwitchListTile(
        contentPadding: EdgeInsets.zero, value: photoAdded,
        onChanged: (v) => setState(() => photoAdded = v),
        title: const Text('ছবি যুক্ত করতে চাই (ঐচ্ছিক)'),
        subtitle: const Text('ছবি না দিলেও বায়োডাটা জমা দেওয়া যাবে।'),
      ),
      const SizedBox(height: 12),
            FilledButton(
        onPressed: () async {
          if (!formKey.currentState!.validate()) return;

          final parsedAge = int.tryParse(age.text.trim());
          if (parsedAge == null || parsedAge < 18) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('বয়স কমপক্ষে ১৮ বছর হতে হবে।'),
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
            await BiodataService().submitBiodata(
              name: name.text,
              age: parsedAge,
              gender: gender,
              district: district,
              upazila: selectedUpazila!,
              education: education.text,
              profession: profession.text,
              maritalStatus: marital,
            );
await PrivateContactService().saveMyPhone(
  phone: phone.text.trim(),
);
            if (!mounted) return;

            showDialog(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('বায়োডাটা জমা হয়েছে'),
                content: const Text(
                  'আপনার তথ্য Firebase-এ সংরক্ষণের জন্য পাঠানো হয়েছে। '
                  'অ্যাডমিন যাচাই ও অনুমোদনের পর এটি অনুসন্ধানে দেখা যাবে।',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('ঠিক আছে'),
                  ),
                ],
              ),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('তথ্য সংরক্ষণ হয়নি: $e')),
            );
          }
        },
        child: const Text('বায়োডাটা জমা দিন'),
      ),
      const SizedBox(height: 10),
      const Text('গোপনীয়তা: ফোন নম্বর, পূর্ণ ঠিকানা ও অভিভাবকের যোগাযোগের তথ্য প্রকাশের আগে স্পষ্ট সম্মতি নেওয়া হবে।',
        style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.5)),
    ])),
  );
  Widget _field(TextEditingController c, String label, {bool required = false, bool number = false}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
      controller: c, keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label),
      validator: (v) {
        if (required && (v == null || v.trim().isEmpty)) return '$label লিখুন';
        if (number && v != null && v.trim().isNotEmpty && int.tryParse(v.trim()) == null) return 'সঠিক বয়স লিখুন';
        return null;
      },
    ));
}
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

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

          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_circle, size: 65, color: green),
                const SizedBox(height: 12),
                Text(user.email ?? 'ইমেইল পাওয়া যায়নি'),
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
),const SizedBox(height: 12),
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
        builder: (_) => const BlockedUsersPage(),
      ),
    );
  },
  icon: const Icon(Icons.block),
  label: const Text('ব্লক করা সদস্য'),
),

                if (user.uid == 'EHNdVKDFHIWyTvMgZ1AGAzz5OAn2') ...[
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
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('লগআউট'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
class SimplePage extends StatelessWidget {
  final String title, message; final IconData icon;
  const SimplePage({super.key, required this.title, required this.icon, required this.message});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 56, color: green), const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8), Text(message, textAlign: TextAlign.center),
      ],
    ))),
  );
}
