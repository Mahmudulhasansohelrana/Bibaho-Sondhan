
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('বিবাহ সন্ধান'),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(Icons.notifications_none),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: green,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.favorite, color: Colors.white, size: 38),
                  const SizedBox(height: 12),
                  const Text(
                    'আপনার জীবনসঙ্গী খুঁজুন',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'বিশ্বাস, সম্মান ও পারিবারিক বন্ধনে নতুন পথচলা।',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'বাল্যবিবাহকে না বলি! 🚫',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'যৌতুককে না বলি! 🚫',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'বিয়ের উপযুক্ত হলে হারাম পন্থা নয় 🚫',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'হালাল উপায়ে বিয়ে করুন ✅',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'বিবাহ সম্পর্কে রাসুলুল্লাহ ﷺ-এর বাণী',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: green,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'يَا مَعْشَرَ الشَّبَابِ، مَنِ اسْتَطَاعَ مِنْكُمُ الْبَاءَةَ فَلْيَتَزَوَّجْ، فَإِنَّهُ أَغَضُّ لِلْبَصَرِ وَأَحْصَنُ لِلْفَرْجِ',
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontSize: 20,
                            height: 2,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'অর্থ: হে যুবসমাজ! তোমাদের মধ্যে যে বিবাহের সামর্থ্য রাখে, সে যেন বিবাহ করে। কেননা এটি দৃষ্টিকে সংযত রাখে এবং লজ্জাস্থানকে হেফাজত করে।',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                            height: 1.7,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'সূত্র: সহিহ বুখারি ৫০৬৬; সহিহ মুসলিম ১৪০০',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: green,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'শুধু মুসলিম পাত্র-পাত্রীর জন্য',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'আপনি কাকে খুঁজছেন?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _HomeTile(
                    icon: Icons.person_search,
                    title: 'পাত্র খুঁজুন',
                    subtitle: 'ছেলেদের বায়োডাটা',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FirebaseSearchPage(
                            initialGender: 'পাত্র',
                          ),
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
                          builder: (_) => const FirebaseSearchPage(
                            initialGender: 'পাত্রী',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE1F2EA),
                  child: Icon(Icons.edit_document, color: green),
                ),
                title: const Text(
                  'নিজের বায়োডাটা জমা দিন',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('প্রাথমিক তথ্য দিয়ে শুরু করুন'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const BiodataFormPage(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'প্রাথমিক কার্যক্রমের এলাকা',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: districts
                  .map(
                    (d) => Chip(
                      avatar: const Icon(Icons.location_on, size: 16),
                      label: Text(d),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            const Text(
              'নিরাপত্তা: বায়োডাটা অ্যাডমিন যাচাইয়ের পর প্রকাশ হবে। যোগাযোগের তথ্য গোপন থাকবে এবং সম্মতি ছাড়া প্রকাশ করা হবে না।',
              style: TextStyle(color: Colors.black54, height: 1.5),
            ),
          ],
        ),
      );
}
