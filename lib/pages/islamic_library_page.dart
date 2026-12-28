import 'package:flutter/material.dart';

const _libraryGreen = Color(0xFF087B56);

class IslamicLibraryPage extends StatelessWidget {
  const IslamicLibraryPage({super.key});

  static const List<_ReadingTopic> _topics = [
    _ReadingTopic(
      title: 'বিয়ের ফজিলত, উদ্দেশ্য ও প্রস্তুতি',
      subtitle: 'বিবাহের উদ্দেশ্য, সামর্থ্য, দায়িত্ব এবং সংসার জীবনের প্রস্তুতি।',
      points: [
        'বিবাহকে পবিত্র ও দায়িত্বশীল বন্ধন হিসেবে গ্রহণ করা।',
        'জীবনসঙ্গী নির্বাচনে দ্বীনদারি, চরিত্র ও দায়িত্ববোধকে গুরুত্ব দেওয়া।',
        'বিয়ের আগে পারস্পরিক প্রত্যাশা ও দায়িত্ব নিয়ে অভিভাবকদের উপস্থিতিতে আলোচনা করা।',
      ],
    ),
    _ReadingTopic(
      title: 'জীবনসঙ্গী নির্বাচনের ইসলামী নির্দেশনা',
      subtitle: 'দ্বীন, উত্তম চরিত্র, সামঞ্জস্য ও পারিবারিক পরামর্শ।',
      points: [
        'দ্বীনদারি ও উত্তম চরিত্রকে অগ্রাধিকার দেওয়া।',
        'বিয়ের সিদ্ধান্তে উভয় পক্ষের সম্মতি ও মর্যাদা নিশ্চিত করা।',
        'তথ্য যাচাই এবং বিশ্বস্ত অভিভাবকের পরামর্শ নেওয়া।',
      ],
    ),
    _ReadingTopic(
      title: 'বিবাহের প্রস্তাব, আকদ ও মোহর',
      subtitle: 'বিয়ের প্রস্তাব, সম্মতি, মোহর এবং নিকাহের মৌলিক বিষয়।',
      points: [
        'নিকাহের শর্ত, সাক্ষী ও মোহর সম্পর্কে নির্ভরযোগ্য আলেমের কাছ থেকে জেনে নেওয়া।',
        'মোহর স্ত্রীর অধিকার; তা সম্মান ও স্বচ্ছতার সঙ্গে নির্ধারণ করা।',
        'যৌতুক দাবি ও চাপ প্রয়োগ থেকে সম্পূর্ণ বিরত থাকা।',
      ],
    ),
    _ReadingTopic(
      title: 'স্বামী-স্ত্রীর অধিকার ও দায়িত্ব',
      subtitle: 'পারস্পরিক সম্মান, ভরণপোষণ, নিরাপত্তা ও ন্যায়সংগত আচরণ।',
      points: [
        'উভয়ে একে অপরের মর্যাদা, গোপনীয়তা ও অধিকার রক্ষা করবেন।',
        'পরিবারের দায়িত্ব ও সিদ্ধান্তে আলোচনা, সহযোগিতা এবং ন্যায় বজায় রাখা।',
        'কোনো ধরনের নির্যাতন, অপমান বা জুলুম থেকে বিরত থাকা।',
      ],
    ),
    _ReadingTopic(
      title: 'দাম্পত্য জীবনে ভালোবাসা ও সদাচরণ',
      subtitle: 'দয়া, ধৈর্য, ক্ষমা, সুন্দর কথা ও মতভেদ সমাধান।',
      points: [
        'কথাবার্তায় কোমলতা ও সম্মান বজায় রাখা।',
        'ভুল বোঝাবুঝি হলে শান্তভাবে কথা বলা এবং প্রয়োজন হলে বিশ্বস্ত মধ্যস্থতা নেওয়া।',
        'একসঙ্গে ইবাদত, দোয়া ও কল্যাণকর কাজে সহযোগিতা করা।',
      ],
    ),
    _ReadingTopic(
      title: 'পরিবার গঠন ও সন্তান প্রতিপালন',
      subtitle: 'ইসলামী পারিবারিক পরিবেশ, শিশুর অধিকার ও নৈতিক শিক্ষা।',
      points: [
        'সন্তানের নিরাপত্তা, স্নেহ, শিক্ষা ও নৈতিক বিকাশে দায়িত্বশীল হওয়া।',
        'পরিবারে সালাত, কুরআন তিলাওয়াত ও সুন্দর আচরণের পরিবেশ গড়ে তোলা।',
        'সন্তানের সামনে পারস্পরিক সম্মানজনক আচরণের উদাহরণ স্থাপন করা।',
      ],
    ),
  ];

  static const List<_BookEntry> _books = [
    _BookEntry('বিবাহ', 'মুফতি মুহাম্মদ তাকি উসমানী', 'বিবাহের বিধান, উদ্দেশ্য ও ইসলামী নির্দেশনা।'),
    _BookEntry('বিয়ে: স্বপ্ন থেকে অষ্টপ্রহর', 'মির্জা ইয়াওয়ার বেগ', 'বিয়ে নির্বাচন থেকে দাম্পত্য জীবনের প্রস্তুতি।'),
    _BookEntry('পরিবার ও পারিবারিক জীবন', 'মাওলানা আবদুর রহীম', 'ইসলামী পরিবার, দায়িত্ব ও পারিবারিক মূল্যবোধ।'),
    _BookEntry('নববধূর উপহার', 'মুফতি রুহুল আমীন যশোরী', 'নববধূর জন্য বিবাহিত জীবনের উপদেশ।'),
    _BookEntry('আদর্শ বিবাহ ও দাম্পত্য', 'শাইখ আবদুল হামিদ ফাইযী', 'বিবাহ ও দাম্পত্য জীবনের ইসলামী আদব।'),
    _BookEntry('বিয়ে', 'রেহনুমা বিনতে আনিস', 'বিয়ে বিষয়ে পাঠ ও পরামর্শ।'),
    _BookEntry('বিয়ের ইন্টারভিউ', 'আনোয়ার হোসাইন মজুমদার', 'বিয়ের আগে জীবনসঙ্গী নির্বাচন ও আলোচনা।'),
    _BookEntry('বিয়ের উপহার', 'অধ্যাপক মুজিবুর রহমান', 'বিবাহিত জীবনের জন্য উপদেশমূলক আলোচনা।'),
    _BookEntry('ইসলামে বিয়ে, তালাক ও যৌনবিধান', 'মাওলানা যফিরুদ্দিন', 'বিবাহ ও পারিবারিক বিধান বিষয়ে আলোচনা।'),
    _BookEntry('আদাবুয যিফাফ (বিবাহের আদব)', 'শাইখ মুহাম্মদ নাসিরুদ্দীন আল-আলবানী', 'সুন্নাহর আলোকে বিবাহ ও দাম্পত্যের আদব।'),
    _BookEntry('ইসলামে পারিবারিক জীবন', 'আব্দুশ শহীদ নাসিম', 'পরিবার গঠন ও পারিবারিক দায়িত্ব।'),
    _BookEntry('বিয়ে নিয়ে কিছু কথা', 'শাইখ আলী তানতাবী', 'বিবাহ বিষয়ে সংক্ষিপ্ত দিকনির্দেশনা।'),
    _BookEntry('লাভ ম্যারেজ', 'শাইখ আলী তানতাবী', 'ভালোবাসা ও বিবাহ বিষয়ে আলোচনা।'),
    _BookEntry('লেট ম্যারেজ', 'শাইখ আলী তানতাবী', 'বিলম্বিত বিবাহ বিষয়ে আলোচনা।'),
    _BookEntry('The Muslim Marriage Guide', 'Ruqaiyyah Waris Maqsood', 'বিবাহ, স্বামী-স্ত্রীর সম্পর্ক ও সুখী দাম্পত্যের নির্দেশনা।'),
  ];

  static const List<_BookEntry> _duaBooks = [
    _BookEntry('হিসনুল মুসলিম (মুসলিমের দুর্গ)', 'সাঈদ ইবন আলী ইবন ওয়াহফ আল-কাহতানী', 'কুরআন ও সুন্নাহভিত্তিক দৈনন্দিন দোয়া ও যিকির।'),
    _BookEntry('আল-আযকার', 'ইমাম ইয়াহইয়া ইবন শরফ আন-নববী', 'দোয়া, যিকির ও দৈনন্দিন আমলের সংকলন।'),
    _BookEntry('আল-হিসনুল হাসীন', 'ইমাম ইবনুল জাযারী', 'বিভিন্ন মাসনূন দোয়া ও যিকিরের সংকলন।'),
    _BookEntry('তুহফাতুল আখইয়ার', 'শাইখ আবদুল আজিজ ইবন বায', 'কুরআন ও সহিহ সুন্নাহ থেকে নির্বাচিত দোয়া ও যিকির।'),
    _BookEntry('আমালুল ইয়াওমি ওয়াল লাইলাহ', 'ইমাম আন-নাসাঈ', 'দিন-রাতের আমল ও দোয়া সম্পর্কিত হাদিসের সংকলন।'),
  ];

  Widget _bookTile(BuildContext context, _BookEntry book, int number) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: Color(0xFFD4EBDD)),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE6F5EB),
          child: Text('$number',
              style: const TextStyle(
                  color: _libraryGreen, fontWeight: FontWeight.w900)),
        ),
        title: Text(book.title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
        subtitle: Text('লেখক/সংকলক: ${book.author}',
            style: const TextStyle(fontSize: 11, height: 1.4)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          const Divider(),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(book.description,
                style: const TextStyle(fontSize: 13, height: 1.5)),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _libraryGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => _BookReaderPage(book: book),
                ),
              ),
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('পৃষ্ঠা ধরে পড়ুন'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topicTile(_ReadingTopic topic) {
    return Card(
      margin: const EdgeInsets.only(top: 9),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFD4EBDD)),
      ),
      child: ExpansionTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE6F5EB),
          child: Icon(Icons.menu_book_rounded, color: _libraryGreen),
        ),
        title: Text(
          topic.title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
        ),
        subtitle: Text(
          topic.subtitle,
          style: const TextStyle(fontSize: 12, height: 1.35),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          const Divider(),
          ...topic.points.map((point) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle,
                        size: 18, color: _libraryGreen),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(point,
                          style: const TextStyle(fontSize: 13, height: 1.45)),
                    ),
                  ],
                ),
              )),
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
              'বিবাহ ও দাম্পত্য জীবন সম্পর্কে ইসলামের শিক্ষা জানুন। প্রতিটি বিষয় আলাদা মেনুতে সাজানো হয়েছে; চাপ দিলে বিস্তারিত পাঠ খুলবে।',
              style: TextStyle(
                color: Color(0xFF174B2C),
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'বিবাহ ও দাম্পত্য বিষয়ক পাঠ',
            style: TextStyle(
              color: _libraryGreen,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          ..._topics.map(_topicTile),
          const SizedBox(height: 22),
          const Text(
            'বিবাহ, দাম্পত্য ও পরিবার বিষয়ক ১৫টি বই',
            style: TextStyle(
              color: _libraryGreen,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          ...List.generate(_books.length,
              (index) => _bookTile(context, _books[index], index + 1)),
          const SizedBox(height: 22),
          const Text(
            'দোয়া ও যিকিরের ৫টি বই',
            style: TextStyle(
              color: _libraryGreen,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          ...List.generate(_duaBooks.length,
              (index) => _bookTile(context, _duaBooks[index], index + 1)),
          const SizedBox(height: 22),
          const Text(
            'প্রতিদিনের ছোট ছোট আমল',
            style: TextStyle(
              color: _libraryGreen,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          _amalCard('সময়মতো পাঁচ ওয়াক্ত সালাত আদায়',
              'দিনের কাজের ব্যস্ততার মধ্যেও সালাতকে অগ্রাধিকার দিন।'),
          _amalCard('সকাল-সন্ধ্যার যিকির ও দোয়া',
              'বিশুদ্ধ সূত্রে বর্ণিত সকাল-সন্ধ্যার যিকির নিয়মিত পড়ার অভ্যাস করুন।'),
          _amalCard('পরিবারের সঙ্গে সালাম ও সুন্দর কথা',
              'ঘরে প্রবেশের সময় সালাম দিন এবং পরিবারের সদস্যদের সঙ্গে কোমল ভাষায় কথা বলুন।'),
          _amalCard('প্রতিদিন কুরআন তিলাওয়াত',
              'অল্প হলেও নিয়মিত কুরআন পড়ুন এবং অর্থ বোঝার চেষ্টা করুন।'),
          _amalCard('জীবনসঙ্গী ও পরিবারের জন্য দোয়া',
              'নিজের পরিবারে প্রশান্তি, ভালোবাসা ও কল্যাণের জন্য আল্লাহর কাছে দোয়া করুন।'),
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

class _BookEntry {
  final String title;
  final String author;
  final String description;

  const _BookEntry(this.title, this.author, this.description);
}

class _ReadingTopic {
  final String title;
  final String subtitle;
  final List<String> points;

  const _ReadingTopic({
    required this.title,
    required this.subtitle,
    required this.points,
  });
}


class _BookReaderPage extends StatefulWidget {
  final _BookEntry book;

  const _BookReaderPage({required this.book});

  @override
  State<_BookReaderPage> createState() => _BookReaderPageState();
}

class _BookReaderPageState extends State<_BookReaderPage> {
  int _page = 0;

  static const List<String> _pageTitles = [
    'বিষয় পরিচিতি',
    'বিবাহের উদ্দেশ্য ও নিয়ত',
    'জীবনসঙ্গী নির্বাচন',
    'অধিকার ও দায়িত্ব',
    'সুন্দর দাম্পত্য জীবন',
    'পরিবার, ধৈর্য ও কল্যাণ',
  ];

  static const List<String> _pageTexts = [
    'এই পাঠ-সহায়িকায় বিবাহ ও পারিবারিক জীবনের গুরুত্বপূর্ণ বিষয়গুলো সহজ ভাষায় সাজানো হয়েছে। মূল বইয়ের পূর্ণাঙ্গ পাঠ, লেখকের বক্তব্য বা কোনো নির্দিষ্ট সংস্করণের বিকল্প হিসেবে এটি তৈরি করা হয়নি। বইটির বিষয়বস্তু বুঝতে এবং নিজের জীবনে প্রয়োগযোগ্য বিষয়গুলো নিয়ে ভাবতে এটি সহায়ক পাঠ হিসেবে ব্যবহার করুন।',
    'ইসলামে বিবাহ একটি দায়িত্বশীল অঙ্গীকার। বিয়ের সিদ্ধান্তে নিয়ত শুদ্ধ রাখা, আল্লাহর সন্তুষ্টি কামনা করা এবং উভয় পক্ষের অধিকার ও মর্যাদা রক্ষার প্রস্তুতি নেওয়া জরুরি। শুধু সামাজিক চাপ বা বাহ্যিক চাকচিক্য নয়—দ্বীন, চরিত্র, সামর্থ্য ও দায়িত্ববোধ বিবেচনায় রাখা উচিত।',
    'জীবনসঙ্গী নির্বাচনে দ্বীনদারি ও উত্তম চরিত্রকে গুরুত্ব দিন। উভয় পক্ষের স্পষ্ট সম্মতি, প্রয়োজনীয় তথ্যের সত্যতা যাচাই এবং ভবিষ্যৎ প্রত্যাশা নিয়ে সম্মানজনক আলোচনা জরুরি। সিদ্ধান্তের আগে বিশ্বস্ত অভিভাবক ও জ্ঞানী ব্যক্তির পরামর্শ নেওয়া যেতে পারে।',
    'স্বামী-স্ত্রী উভয়েরই অধিকার ও দায়িত্ব রয়েছে। পারস্পরিক সম্মান, নিরাপত্তা, ভরণপোষণ, বিশ্বস্ততা, গোপনীয়তা এবং ন্যায়সংগত আচরণ দাম্পত্য জীবনের ভিত্তি। কোনো পক্ষের ওপর জুলুম, অপমান বা নির্যাতন গ্রহণযোগ্য নয়। নির্দিষ্ট মাসআলার ক্ষেত্রে নির্ভরযোগ্য আলেমের পরামর্শ নিন।',
    'সুন্দর দাম্পত্য গড়ে ওঠে কোমল কথা, ধৈর্য, ক্ষমা, কৃতজ্ঞতা এবং খোলামেলা আলোচনার মাধ্যমে। মতভেদ হলে অপমান বা হুমকি নয়—শান্তভাবে কথা বলুন। ভুল হলে স্বীকার করুন, প্রয়োজন হলে বিশ্বস্ত মধ্যস্থতাকারীর সাহায্য নিন এবং একে অপরের ব্যক্তিগত মর্যাদা রক্ষা করুন।',
    'পরিবারে ইবাদত, স্নেহ, নিরাপত্তা ও সুন্দর আচরণের পরিবেশ গড়ে তুলুন। সন্তানদের শিক্ষা, যত্ন ও সুরক্ষাকে গুরুত্ব দিন। প্রতিদিনের জীবনে সালাত, দোয়া, কুরআন তিলাওয়াত এবং পারস্পরিক সহযোগিতার অভ্যাস করুন। পড়া বিষয়গুলো নিজের জীবনে কীভাবে প্রয়োগ করবেন, তা নিয়ে ভাবুন।',
  ];

  @override
  Widget build(BuildContext context) {
    final progress = (_page + 1) / _pageTexts.length;
    return Scaffold(
      backgroundColor: const Color(0xFFF7FBF8),
      appBar: AppBar(
        title: const Text('বই পাঠ'),
        backgroundColor: _libraryGreen,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.book.title,
                style: const TextStyle(
                  color: _libraryGreen,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text('লেখক/সংকলক: ${widget.book.author}',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress,
                color: _libraryGreen,
                backgroundColor: const Color(0xFFDDEEE3),
                minHeight: 6,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 8),
              Text('পৃষ্ঠা ${_page + 1} / ${_pageTexts.length}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _libraryGreen,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFD4EBDD)),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_pageTitles[_page],
                          style: const TextStyle(
                            color: _libraryGreen,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(_pageTexts[_page],
                          textAlign: TextAlign.justify,
                          style: const TextStyle(fontSize: 16, height: 1.9),
                        ),
                        if (_page == 0) ...[
                          const SizedBox(height: 18),
                          const Text(
                            'নোট: এটি অ্যাপের তৈরি সাধারণ পাঠ-সহায়িকা; তালিকাভুক্ত প্রকাশিত বইটির হুবহু বা পূর্ণাঙ্গ পাঠ নয়।',
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _page == 0
                          ? null
                          : () => setState(() => _page--),
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('আগের পৃষ্ঠা'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _libraryGreen,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _page == _pageTexts.length - 1
                          ? null
                          : () => setState(() => _page++),
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('পরের পৃষ্ঠা'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
