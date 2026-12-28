import 'package:flutter/material.dart';

const _libraryGreen = Color(0xFF087B56);

class IslamicLibraryPage extends StatelessWidget {
  const IslamicLibraryPage({super.key});

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: _libraryGreen, size: 25),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _libraryGreen,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _readingCard(String title, String description) {
    return Container(
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD4EBDD)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.menu_book_rounded,
              color: _libraryGreen, size: 25),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 15)),
                const SizedBox(height: 4),
                Text(description,
                    style: const TextStyle(
                        fontSize: 13, height: 1.4, color: Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _amalCard(String title, String description) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1FAF3),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded,
              color: _libraryGreen, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 14)),
                const SizedBox(height: 3),
                Text(description,
                    style: const TextStyle(
                        fontSize: 12, height: 1.4, color: Colors.black87)),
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
      backgroundColor: const Color(0xFFF7FBF8),
      appBar: AppBar(
        title: const Text('ইসলামী বই ও আমল'),
        backgroundColor: _libraryGreen,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE2F6E8), Color(0xFFF7FBEF)],
              ),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFB8E1C5)),
            ),
            child: const Text(
              'সুন্দর দাম্পত্য জীবন গড়তে ইসলামের শিক্ষা জানুন, শিখুন এবং দৈনন্দিন জীবনে আমল করার চেষ্টা করুন।',
              style: TextStyle(
                color: Color(0xFF174B2C),
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle(Icons.auto_stories_rounded, 'দাম্পত্য জীবন বিষয়ে পাঠ'),
          _readingCard(
            'বিয়ের উদ্দেশ্য ও প্রস্তুতি',
            'বিয়ে কেন, জীবনসঙ্গী নির্বাচনে দ্বীনদারি, দায়িত্ববোধ এবং সংসার জীবনের প্রস্তুতি।',
          ),
          _readingCard(
            'স্বামী-স্ত্রীর পারস্পরিক অধিকার',
            'একে অপরের প্রতি দায়িত্ব, সম্মান, বিশ্বস্ততা, সদাচরণ ও ন্যায়সংগত আচরণ।',
          ),
          _readingCard(
            'ভালোবাসা, দয়া ও পারিবারিক বন্ধন',
            'পরিবারে কোমল ব্যবহার, ধৈর্য, ক্ষমা, পরামর্শ এবং ভুল বোঝাবুঝি সুন্দরভাবে সমাধান।',
          ),
          _readingCard(
            'সন্তান প্রতিপালন ও ইসলামী পরিবার',
            'সন্তানের উত্তম শিক্ষা, পারিবারিক পরিবেশ এবং নৈতিকতা গঠনে অভিভাবকের দায়িত্ব।',
          ),
          const SizedBox(height: 22),
          _sectionTitle(Icons.wb_twilight_rounded, 'প্রতিদিনের ছোট ছোট আমল'),
          _amalCard(
            'সময়মতো পাঁচ ওয়াক্ত সালাত আদায়',
            'দিনের কাজের ব্যস্ততার মধ্যেও সালাতকে অগ্রাধিকার দিন।',
          ),
          _amalCard(
            'সকাল-সন্ধ্যার যিকির ও দোয়া',
            'বিশুদ্ধ সূত্রে বর্ণিত সকাল-সন্ধ্যার যিকির নিয়মিত পড়ার অভ্যাস করুন।',
          ),
          _amalCard(
            'পরিবারের সঙ্গে সালাম ও সুন্দর কথা',
            'ঘরে প্রবেশের সময় সালাম দিন এবং পরিবারের সদস্যদের সঙ্গে কোমল ভাষায় কথা বলুন।',
          ),
          _amalCard(
            'প্রতিদিন কুরআন তিলাওয়াত',
            'অল্প হলেও নিয়মিত কুরআন পড়ুন এবং অর্থ বোঝার চেষ্টা করুন।',
          ),
          _amalCard(
            'জীবনসঙ্গী ও পরিবারের জন্য দোয়া',
            'নিজের পরিবারে প্রশান্তি, ভালোবাসা ও কল্যাণের জন্য আল্লাহর কাছে দোয়া করুন।',
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE2D4A2)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('কুরআনের দোয়া — সূরা আল-ফুরকান, ২৫:৭৪',
                    style: TextStyle(
                        color: _libraryGreen, fontWeight: FontWeight.w900)),
                SizedBox(height: 8),
                Text(
                  'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 19, height: 1.8),
                ),
                SizedBox(height: 8),
                Text(
                  'অর্থ: হে আমাদের রব! আমাদের স্ত্রী ও সন্তানদের পক্ষ থেকে আমাদের জন্য চোখের শীতলতা দান করুন এবং আমাদের মুত্তাকিদের নেতা বানান।',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}
