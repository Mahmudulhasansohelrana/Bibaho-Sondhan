import 'package:flutter/material.dart';
import 'support_chat_page.dart';
import 'feedback_page.dart';
import 'template_crop_icon.dart';

const Color _green = Color(0xFF087B56);

class ActivitiesSection extends StatelessWidget {
  const ActivitiesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final activities = <Widget>[
          _activity(context, const Rect.fromLTWH(82, 1248, 92, 60), 'ইসলামিক\nপরামর্শ', const _InfoPage(kind: 0), compact: true),
          _activity(context, const Rect.fromLTWH(282, 1247, 108, 61), 'সচেতনতামূলক\nবার্তা', const _InfoPage(kind: 1), compact: true),
          _activity(context, const Rect.fromLTWH(510, 1243, 94, 67), 'সহায়তা\nকেন্দ্র', null, compact: true),
          _activity(context, const Rect.fromLTWH(698, 1245, 92, 62), 'নিয়ম ও\nশর্তাবলী', const _InfoPage(kind: 2), compact: true),
        ];

        if (constraints.maxWidth < 440) {
          // Keep all four activities in one compact row so the Hadith
          // section below remains visible without the activities taking
          // excessive vertical space.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < activities.length; i++) ...[
                if (i > 0)
                  Container(
                    width: 1,
                    height: 54,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    color: const Color(0xFF39B96C),
                  ),
                Expanded(
                  child: _activity(
                    context,
                    const Rect.fromLTWH(82, 1248, 92, 60),
                    i == 0 ? 'ইসলামিক\\nপরামর্শ'
                        : i == 1 ? 'সচেতনতামূলক\\nবার্তা'
                        : i == 2 ? 'সহায়তা\\nকেন্দ্র'
                        : 'নিয়ম ও\\nশর্তাবলী',
                    i == 0 ? const _InfoPage(kind: 0)
                        : i == 1 ? const _InfoPage(kind: 1)
                        : i == 2 ? null
                        : const _InfoPage(kind: 2),
                    compact: true,
                  ),
                ),
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _activity(context, const Rect.fromLTWH(82, 1248, 92, 60), 'ইসলামিক\nপরামর্শ', const _InfoPage(kind: 0))),
            _divider(),
            Expanded(child: _activity(context, const Rect.fromLTWH(282, 1247, 108, 61), 'সচেতনতামূলক\nবার্তা', const _InfoPage(kind: 1))),
            _divider(),
            Expanded(child: _activity(context, const Rect.fromLTWH(510, 1243, 94, 67), 'সহায়তা\nকেন্দ্র', null)),
            _divider(),
            Expanded(child: _activity(context, const Rect.fromLTWH(698, 1245, 92, 62), 'নিয়ম ও\nশর্তাবলী', const _InfoPage(kind: 2))),
          ],
        );
      },
    );
  }

  Widget _divider() => Container(
    width: 1.2,
    height: 96,
    margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
    color: const Color(0xFF39B96C),
  );

  Widget _activity(
    BuildContext context,
    Rect sourceRect,
    String title,
    Widget? page, {
    bool compact = false,
  }) =>
    Material(
      color: compact ? const Color(0xFFF4FBF6) : Colors.white,
      borderRadius: BorderRadius.circular(compact ? 13 : 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(compact ? 13 : 0),
        onTap: () {
          if (page != null) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => page));
          } else {
            showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (sheet) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'সহায়তা কেন্দ্র',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _green,
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.chat, color: _green),
                      title: const Text('এডমিনের সাথে চ্যাট'),
                      onTap: () {
                        Navigator.pop(sheet);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => const SupportChatPage(),
                        ));
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.report, color: _green),
                      title: const Text('মতামত ও অভিযোগ'),
                      onTap: () {
                        Navigator.pop(sheet);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => const FeedbackPage(),
                        ));
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          }
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 13 : 0),
            border: compact
                ? Border.all(color: const Color(0xFFD5EBDD))
                : null,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 7 : 1,
            vertical: compact ? 8 : 5,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: compact ? 34 : 42,
                height: compact ? 34 : 42,
                child: TemplateCropIcon(sourceRect: sourceRect),
              ),
              SizedBox(height: compact ? 4 : 7),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  color: const Color(0xFF171717),
                  fontSize: compact ? 11 : 12,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
}
class _InfoPage extends StatelessWidget {
  final int kind;
  const _InfoPage({required this.kind});

  @override
  Widget build(BuildContext context) {
    final titles = ['ইসলামিক পরামর্শ', 'সচেতনতামূলক বার্তা', 'নিয়ম ও শর্তাবলী'];
    final sections = <List<List<String>>>[
      [
        ['বিয়ের প্রস্তুতি', 'বিয়ে একটি গুরুত্বপূর্ণ দায়িত্ব ও অঙ্গীকার। দ্বীনদারি, উত্তম চরিত্র, দায়িত্ববোধ, পারস্পরিক সম্মান ও মানসিক প্রস্তুতিকে গুরুত্ব দিন। সামাজিক চাপের কারণে তাড়াহুড়া করে সিদ্ধান্ত নেবেন না।'],
        ['জীবনসঙ্গী নির্বাচন', 'সততা, ধর্মীয় মূল্যবোধ, পারস্পরিক বোঝাপড়া, পরিবার ও ভবিষ্যৎ প্রত্যাশা নিয়ে শালীনভাবে আলোচনা করুন। পরিচয়, বয়স, বৈবাহিক অবস্থা, শিক্ষা ও পেশার তথ্য পরিবার বা অভিভাবকের সহায়তায় যাচাই করুন।'],
        ['দাম্পত্য অধিকার ও দায়িত্ব', 'স্বামী-স্ত্রী উভয়েরই সদাচরণ, বিশ্বস্ততা, মর্যাদা রক্ষা, পরামর্শ, ধৈর্য ও দায়িত্ব পালনের চেষ্টা করা উচিত। মতবিরোধ হলে অপমান বা সহিংসতা নয়—শান্ত আলোচনা ও বিশ্বস্ত সহায়তা নিন।'],
        ['কুরআনের দিকনির্দেশনা', '“তিনি তোমাদের জন্য তোমাদের মধ্য থেকেই জীবনসঙ্গী সৃষ্টি করেছেন, যাতে তোমরা তাদের কাছে প্রশান্তি পাও; এবং তোমাদের মধ্যে ভালোবাসা ও দয়া সৃষ্টি করেছেন।” — সূরা আর-রূম ৩০:২১ (ভাবার্থ)।'],
        ['বিবাহের সামর্থ্য ও সংযম', 'রাসুলুল্লাহ ﷺ সামর্থ্যবান যুবকদের বিবাহের নির্দেশ দিয়েছেন; এতে দৃষ্টি সংযত রাখা ও পবিত্রতা রক্ষা সহজ হয়। — সহিহ বুখারি ৫০৬৬; সহিহ মুসলিম ১৪০০।'],
        ['পরামর্শ', 'এগুলো সাধারণ শিক্ষামূলক দিকনির্দেশনা। ব্যক্তিগত শরয়ি জটিল বিষয়ে যোগ্য আলেমের পরামর্শ নিন।'],
      ],
      [
        ['বাল্যবিবাহ নয়', 'আইনসম্মত বয়সের আগে বিয়ে নয়। উভয়ের স্বাধীন সম্মতি, পরিপক্বতা, নিরাপত্তা ও কল্যাণ নিশ্চিত করুন। জোরপূর্বক বিয়ে বা চাপ প্রয়োগ করবেন না।'],
        ['যৌতুকমুক্ত বিয়ে', 'যৌতুক দাবি, চাপ বা হয়রানি করবেন না। বিয়েকে আর্থিক লেনদেন বা প্রদর্শনীর প্রতিযোগিতা না বানিয়ে সহজ ও সম্মানজনক রাখুন।'],
        ['সঠিক বায়োডাটা', 'বয়স, বৈবাহিক অবস্থা, পেশা, শিক্ষা, ঠিকানা ও পারিবারিক তথ্য সত্যভাবে দিন। ভুয়া ছবি, পরিচয় বা তথ্য ব্যবহার করবেন না।'],
        ['প্রতারণা থেকে সতর্কতা', 'অপরিচিত কাউকে OTP, পাসওয়ার্ড, ব্যাংক বা মোবাইল আর্থিক সেবার PIN, ব্যক্তিগত নথি কিংবা টাকা দেবেন না। সন্দেহজনক অর্থ দাবি বা হুমকি পেলে যোগাযোগ বন্ধ করে অ্যাডমিনকে জানান।'],
        ['ছবি ও গোপনীয়তা', 'অন্যের ছবি বা বায়োডাটা অনুমতি ছাড়া সংরক্ষণ, প্রকাশ বা ছড়িয়ে দেবেন না। অশালীন বার্তা, হয়রানি ও অনাকাঙ্ক্ষিত যোগাযোগ থেকে বিরত থাকুন।'],
      ],
      [
        ['১. সঠিক তথ্য দিন', 'নিজের বা অভিভাবকের অনুমতিপ্রাপ্ত তথ্য দিন। মিথ্যা বয়স, পরিচয়, বৈবাহিক অবস্থা, পেশা, শিক্ষা বা ছবি দেওয়া নিষিদ্ধ।'],
        ['২. অনুমোদন ও প্রকাশ', 'বায়োডাটা অ্যাডমিন পর্যালোচনা ও অনুমোদনের পর প্রকাশিত হতে পারে। ভুল তথ্য, নিয়মভঙ্গ, অভিযোগ বা নিরাপত্তাজনিত কারণে অ্যাডমিন বায়োডাটা বাতিল বা প্রকাশনা স্থগিত করতে পারেন।'],
        ['৩. গোপনীয়তা', 'ব্যক্তিগত যোগাযোগের তথ্য গোপন রাখার চেষ্টা করা হয়; তবে অনলাইনে শতভাগ ঝুঁকিমুক্তির নিশ্চয়তা নেই। প্রয়োজন ছাড়া সংবেদনশীল তথ্য দেবেন না এবং অন্যের তথ্য গোপন রাখুন।'],
        ['৪. সম্মতিপূর্ণ যোগাযোগ', 'অপর পক্ষের সম্মতি ও পছন্দকে সম্মান করুন। বারবার অনাকাঙ্ক্ষিত বার্তা, হয়রানি, অশালীন ভাষা, হুমকি বা চাপ প্রয়োগ নিষিদ্ধ।'],
        ['৫. নিষিদ্ধ কাজ', 'প্রতারণা, ভুয়া অ্যাকাউন্ট, যৌতুক দাবি, অর্থ আত্মসাৎ, ব্যক্তিগত ছবি ছড়ানো, স্প্যাম ও অ্যাপের অপব্যবহার করা যাবে না। অভিযোগ প্রমাণিত হলে অ্যাকাউন্ট বা বায়োডাটার বিরুদ্ধে ব্যবস্থা নেওয়া হতে পারে।'],
        ['৬. নিজ দায়িত্বে যাচাই', 'অ্যাডমিনের অনুমোদন কোনো ব্যক্তির পরিচয়, চরিত্র বা তথ্যের শতভাগ নিশ্চয়তা নয়। বিয়ের সিদ্ধান্তের আগে পরিবার/অভিভাবকের সহায়তায় সরাসরি যথাযথ যাচাই করুন।'],
        ['৭. অভিযোগ ও সহায়তা', 'সমস্যা, ভুল তথ্য বা হয়রানির ঘটনা জানাতে সহায়তা কেন্দ্রের চ্যাট অথবা মতামত ও অভিযোগ অপশন ব্যবহার করুন। প্রয়োজনীয় প্রমাণ সংরক্ষণ করুন।'],
        ['নীতিমালা', 'অ্যাপ ব্যবহার অব্যাহত রাখলে আপনি এই নিয়মগুলো মেনে চলতে সম্মত হচ্ছেন। প্রয়োজনে নীতিমালা হালনাগাদ করা হতে পারে।'],
      ],
    ];

    return Scaffold(
      appBar: AppBar(title: Text(titles[kind]), backgroundColor: _green, foregroundColor: Colors.white),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final item in sections[kind])
          Card(elevation: 0, color: const Color(0xFFEAF5EE), margin: const EdgeInsets.only(bottom: 10),
            child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF174B38))),
              const SizedBox(height: 8),
              Text(item[1], style: const TextStyle(height: 1.6)),
            ]))),
      ]),
    );
  }
}
