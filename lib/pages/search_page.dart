import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:bd_locations/bd_locations.dart';

import '../services/biodata_service.dart';
import '../services/favorite_service.dart';
import '../services/contact_request_service.dart';
import '../services/safety_service.dart';

const _searchGreen = Color(0xFF087B56);

class FirebaseSearchPage extends StatefulWidget {
  final String initialGender;

  const FirebaseSearchPage({
    super.key,
    this.initialGender = 'পাত্রী',
  });

  @override
  State<FirebaseSearchPage> createState() =>
      _FirebaseSearchPageState();
}

class _FirebaseSearchPageState extends State<FirebaseSearchPage> {
  late String gender;
  late String appliedGender;

  String district = 'রাজশাহী';
  String upazila = '';

  String appliedDistrict = 'রাজশাহী';
  String appliedUpazila = '';

  final ageController = TextEditingController();
  final educationController = TextEditingController();

  final Set<String> _blockedIds = {};

  bool _loadingBlocked = true;
  bool _checkingAge = true;
  bool _isAdult = false;

  int? minAge;
  int? maxAge;
  String appliedEducation = '';

  List<District> get _districtOptions => BdLocations.districts;

  List<Upazila> get _upazilaOptions {
    final selectedDistrict = _districtOptions.firstWhere(
      (item) => item.nameBn == district,
      orElse: () => _districtOptions.first,
    );

    return BdLocations.getUpazilasByDistrict(
      selectedDistrict.id,
    );
  }

  @override
  void initState() {
    super.initState();

    gender = widget.initialGender;
    appliedGender = widget.initialGender;

    _loadBlockedUsers();
    _checkMyAge();
  }

  Future<void> _checkMyAge() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          _isAdult = false;
          _checkingAge = false;
        });
      }
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('biodata')
          .doc(user.uid)
          .get();

      final ageValue = doc.data()?['age'];
      final age = ageValue is int
          ? ageValue
          : int.tryParse('$ageValue');

      if (mounted) {
        setState(() {
          // বয়স না দিলে সার্চ করা যাবে।
          // বয়স দিলে কমপক্ষে ১৮ হতে হবে।
          _isAdult = age == null || age >= 18;
          _checkingAge = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAdult = false;
          _checkingAge = false;
        });
      }
    }
  }

  Future<void> _reportUser(String targetUid) async {
    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('বায়োডাটা রিপোর্ট করুন'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'রিপোর্টের কারণ লিখুন',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, controller.text.trim()),
            child: const Text('জমা দিন'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (reason == null || reason.trim().isEmpty) return;

    try {
      await SafetyService().reportBiodata(
        targetUid: targetUid,
        reason: reason,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('রিপোর্ট জমা হয়েছে।')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('রিপোর্ট জমা হয়নি: $e')),
      );
    }
  }

  Future<void> _loadBlockedUsers() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() => _loadingBlocked = false);
      }
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('blocked')
          .get();

      if (!mounted) return;

      setState(() {
        _blockedIds.addAll(
          snapshot.docs.map((doc) => doc.id),
        );
      });
    } catch (e) {
      debugPrint('Blocked users load error: $e');
    } finally {
      if (mounted) {
        setState(() => _loadingBlocked = false);
      }
    }
  }

  Future<void> _blockUser(String targetUid) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('সদস্য ব্লক করবেন?'),
        content: const Text(
          'ব্লক করলে এই সদস্যের বায়োডাটা আপনার অনুসন্ধানে দেখা যাবে না।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ব্লক করুন'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await SafetyService().blockUser(targetUid: targetUid);

      if (!mounted) return;

      setState(() => _blockedIds.add(targetUid));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('সদস্যটি ব্লক করা হয়েছে।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ব্লক করা যায়নি: $e')),
      );
    }
  }

  @override
  void dispose() {
    ageController.dispose();
    educationController.dispose();
    super.dispose();
  }

  void _search() {
    final rawAge = ageController.text.trim()
        .replaceAll('–', '-')
        .replaceAll('—', '-');

    int? low;
    int? high;

    if (rawAge.isNotEmpty) {
      final parts = rawAge
          .split('-')
          .map((e) => e.trim())
          .toList();

      if (parts.length == 1) {
        low = int.tryParse(parts[0]);
        high = low;
      } else if (parts.length == 2) {
        low = int.tryParse(parts[0]);
        high = int.tryParse(parts[1]);
      }

      if (low == null ||
          high == null ||
          low < 18 ||
          high < low) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('বয়স লিখুন এভাবে: ২২-৩০ অথবা ২৫'),
          ),
        );
        return;
      }
    }

    setState(() {
      appliedGender = gender;
      appliedDistrict = district;
      appliedUpazila = upazila;
      minAge = low;
      maxAge = high;
      appliedEducation =
          educationController.text.trim().toLowerCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingAge) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_isAdult) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('পাত্র-পাত্রীর অনুসন্ধান'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'বয়স ১৮ বছরের কম হলে পাত্র-পাত্রীর অনুসন্ধান সুবিধা ব্যবহার করা যাবে না।',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final upazilaOptions = _upazilaOptions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('পাত্র-পাত্রীর অনুসন্ধান'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'কাকে খুঁজছেন?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'পাত্র',
                label: Text('পাত্র'),
                icon: Icon(Icons.person),
              ),
              ButtonSegment(
                value: 'পাত্রী',
                label: Text('পাত্রী'),
                icon: Icon(Icons.person_outline),
              ),
            ],
            selected: {gender},
            onSelectionChanged: (v) {
              setState(() => gender = v.first);
            },
          ),

          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            value: district,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'জেলা নির্বাচন করুন',
              border: OutlineInputBorder(),
            ),
            items: _districtOptions.map((item) {
              return DropdownMenuItem<String>(
                value: item.nameBn,
                child: Text(item.nameBn),
              );
            }).toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  district = v;
                  upazila = '';
                });
              }
            },
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: upazila.isEmpty ? null : upazila,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'উপজেলা (ঐচ্ছিক)',
              hintText: 'উপজেলা নির্বাচন করুন',
              border: OutlineInputBorder(),
            ),
            items: upazilaOptions.map((item) {
              return DropdownMenuItem<String>(
                value: item.nameBn,
                child: Text(item.nameBn),
              );
            }).toList(),
            onChanged: (v) {
              setState(() {
                upazila = v ?? '';
              });
            },
          ),

          const SizedBox(height: 12),

          TextField(
            controller: ageController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'বয়সের সীমা (ঐচ্ছিক)',
              hintText: 'যেমন: ২২-৩০ অথবা ২৫',
            ),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: educationController,
            decoration: const InputDecoration(
              labelText: 'শিক্ষাগত যোগ্যতা (ঐচ্ছিক)',
              hintText: 'যেমন: স্নাতক',
            ),
          ),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _search,
            icon: const Icon(Icons.search),
            label: const Text('অনুসন্ধান করুন'),
          ),

          const SizedBox(height: 22),

          const Text(
            'অনুমোদিত বায়োডাটা',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          if (_loadingBlocked)
            const Center(
              child: CircularProgressIndicator(),
            )
          else
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: BiodataService().approvedBiodata(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _SearchMessage(
                    icon: Icons.error_outline,
                    message:
                        'তথ্য আনতে সমস্যা হয়েছে। ইন্টারনেট ও লগইন যাচাই করুন।',
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                final matches = docs.where((doc) {
                  if (_blockedIds.contains(doc.id)) {
                    return false;
                  }

                  final data = doc.data();
                  final age = data['age'];

                  final profileAge =
                      age is int ? age : int.tryParse('$age');

                  final profileGender =
                      data['gender']?.toString() ?? '';

                  final profileDistrict =
                      data['district']?.toString() ?? '';

                  final profileUpazila =
                      data['upazila']?.toString() ?? '';

                  final profileEducation =
                      data['education']
                              ?.toString()
                              .toLowerCase() ??
                          '';

                  // বয়স উল্লেখ না থাকলে বায়োডাটা বাদ যাবে না।
                  // বয়স দেওয়া থাকলে ১৮ বছরের কমের বায়োডাটা বাদ যাবে।
                  if (profileAge != null && profileAge < 18) {
                    return false;
                  }

                  if (profileGender != appliedGender ||
                      profileDistrict != appliedDistrict) {
                    return false;
                  }

                  if (appliedUpazila.isNotEmpty &&
                      profileUpazila != appliedUpazila) {
                    return false;
                  }

                  // বয়সের ফিল্টার ব্যবহার করলে বয়সহীন বায়োডাটা বাদ যাবে।
                  if (minAge != null &&
                      (profileAge == null ||
                          profileAge < minAge!)) {
                    return false;
                  }

                  if (maxAge != null &&
                      (profileAge == null ||
                          profileAge > maxAge!)) {
                    return false;
                  }

                  if (appliedEducation.isNotEmpty &&
                      !profileEducation.contains(
                        appliedEducation,
                      )) {
                    return false;
                  }

                  return true;
                }).toList();

                if (matches.isEmpty) {
                  return const _SearchMessage(
                    icon: Icons.manage_search,
                    message:
                        'এই শর্তে কোনো অনুমোদিত বায়োডাটা পাওয়া যায়নি। অন্য শর্ত দিয়ে খুঁজুন।',
                  );
                }

                return Column(
                  children: matches.map((doc) {
                    final data = doc.data();
                    final profileAge = data['age'] is int
                        ? data['age'] as int
                        : int.tryParse('${data['age']}');

                    final ageText = profileAge == null
                        ? 'বয়স উল্লেখ নেই'
                        : '$profileAge বছর';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE1F2EA),
                              child: Icon(
                                Icons.person,
                                color: _searchGreen,
                              ),
                            ),
                            title: Text(
                              data['name']?.toString() ??
                                  'নাম উল্লেখ নেই',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '$ageText • '
                              '${data['district'] ?? ''}, '
                              '${data['upazila'] ?? ''}\n'
                              'শিক্ষা: ${data['education'] ?? 'উল্লেখ নেই'}\n'
                              'পেশা: ${data['profession'] ?? 'উল্লেখ নেই'}',
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _FavoriteButton(
                                  biodataId: doc.id,
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'report') {
                                      _reportUser(doc.id);
                                    } else if (value == 'block') {
                                      _blockUser(doc.id);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'report',
                                      child: Text('রিপোর্ট করুন'),
                                    ),
                                    PopupMenuItem(
                                      value: 'block',
                                      child: Text('ব্লক করুন'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              12, 0, 12, 12,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    await ContactRequestService()
                                        .sendRequest(
                                      targetUid: doc.id,
                                    );

                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'যোগাযোগের অনুরোধ পাঠানো হয়েছে।',
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'অনুরোধ পাঠানো যায়নি: $e',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(
                                  Icons.contact_phone,
                                ),
                                label: const Text(
                                  'যোগাযোগের অনুরোধ',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),

          const SizedBox(height: 12),

          const Text(
            'গোপনীয়তা: এই তালিকায় শুধু অ্যাডমিন অনুমোদিত বায়োডাটা দেখানো হয়। ফোন নম্বর এখানে প্রকাশ করা হয় না।',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchMessage extends StatelessWidget {
  final IconData icon;
  final String message;

  const _SearchMessage({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            Icon(
              icon,
              size: 46,
              color: _searchGreen,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteButton extends StatefulWidget {
  final String biodataId;

  const _FavoriteButton({
    required this.biodataId,
  });

  @override
  State<_FavoriteButton> createState() =>
      _FavoriteButtonState();
}

class _FavoriteButtonState extends State<_FavoriteButton> {
  bool favorite = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    try {
      final result =
          await FavoriteService().isFavorite(
        widget.biodataId,
      );

      if (mounted) {
        setState(() {
          favorite = result;
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      if (favorite) {
        await FavoriteService().removeFavorite(
          widget.biodataId,
        );
      } else {
        await FavoriteService().addFavorite(
          biodataId: widget.biodataId,
        );
      }

      if (mounted) {
        setState(() => favorite = !favorite);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('সংরক্ষণ করা যায়নি: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.verified,
          color: _searchGreen,
        ),
        IconButton(
          onPressed: loading ? null : _toggleFavorite,
          icon: Icon(
            favorite
                ? Icons.favorite
                : Icons.favorite_border,
            color: favorite ? Colors.red : Colors.grey,
          ),
        ),
      ],
    );
  }
}
