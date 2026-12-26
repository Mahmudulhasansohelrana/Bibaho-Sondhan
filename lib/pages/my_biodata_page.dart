
import 'package:flutter/material.dart';
import '../services/biodata_service.dart';
import 'edit_biodata_page.dart';

class MyBiodataPage extends StatefulWidget {
  const MyBiodataPage({super.key});

  @override
  State<MyBiodataPage> createState() => _MyBiodataPageState();
}

class _MyBiodataPageState extends State<MyBiodataPage> {
  late Future<Map<String, dynamic>?> biodataFuture;
  bool isCancelling = false;

  @override
  void initState() {
    super.initState();
    loadBiodata();
  }

  void loadBiodata() {
    biodataFuture = BiodataService().getMyBiodata();
  }

  Future<void> _cancelSubmission() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('বায়োডাটা জমার অনুরোধ বাতিল'),
        content: const Text(
          'আপনার অনুমোদনের অপেক্ষায় থাকা বায়োডাটা মুছে যাবে। '
          'পরে চাইলে আবার নতুন করে বায়োডাটা জমা দিতে পারবেন। '
          'আপনি কি নিশ্চিত?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('হ্যাঁ, বাতিল করুন'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => isCancelling = true);

    try {
      await BiodataService().cancelMyPendingBiodata();

      if (!mounted) return;

      setState(() {
        isCancelling = false;
        loadBiodata();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('বায়োডাটা জমার অনুরোধ বাতিল করা হয়েছে।'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() => isCancelling = false);

      final message = error.toString();
      final isPermissionError =
          message.contains('permission-denied');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isPermissionError
                ? 'বাতিল করা যায়নি। Firestore Rules-এ অনুমতি পরীক্ষা করুন।'
                : message.replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('আমার বায়োডাটা')),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: biodataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('তথ্য লোড করা যায়নি। আবার চেষ্টা করুন।'),
            );
          }

          final data = snapshot.data;

          if (data == null) {
            return const Center(
              child: Text('আপনি এখনো কোনো বায়োডাটা জমা দেননি।'),
            );
          }

          final status = data['status']?.toString() ?? 'pending';
          final statusText = status == 'approved'
              ? 'অনুমোদিত'
              : 'অনুমোদনের অপেক্ষায়';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.account_circle,
                        size: 70,
                        color: Color(0xFF087B56),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        data['name']?.toString() ?? 'নাম নেই',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: status == 'approved'
                              ? Colors.green
                              : Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              _section('ব্যক্তিগত তথ্য'),
              _info('বায়োডাটার ধরন', data['gender']),
              _info('বয়স', '${data['age'] ?? '-'} বছর'),
              _info('জেলা', data['district']),
              _info('উপজেলা', data['upazila']),
              _info('শিক্ষাগত যোগ্যতা', data['education']),
              _info('পেশা', data['profession']),
              _info('বৈবাহিক অবস্থা', data['maritalStatus']),
              _info('গায়ের রং', data['complexion']),
              _info('উচ্চতা', data['height']),

              _section('পারিবারিক তথ্য'),
              _info('বাবার নাম', data['fatherName']),
              _info('বাবার পেশা', data['fatherProfession']),
              _info('মায়ের নাম', data['motherName']),
              _info('মায়ের পেশা', data['motherProfession']),
              _info('ভাই-বোনের সংখ্যা', data['siblingsCount']),
              _info('পরিবারে অবস্থান', data['birthOrder']),
              _info(
                'পারিবারিক আর্থিক অবস্থা',
                data['familyFinancialCondition'],
              ),
              _info('পরিবারের ধরন', data['familyType']),

              _section('পেশাগত তথ্য'),
              _info('কাজের ধরন', data['jobType']),
              _info('প্রতিষ্ঠানের নাম', data['institution']),
              _info('পদবি', data['designation']),

              _section('পছন্দ ও প্রত্যাশা'),
              _info('কেমন পাত্র/পাত্রী চান', data['preferredPartner']),

              const SizedBox(height: 16),

              FilledButton.icon(
                onPressed: () async {
                  final changed = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditBiodataPage(data: data),
                    ),
                  );

                  if (changed == true && mounted) {
                    setState(loadBiodata);
                  }
                },
                icon: const Icon(Icons.edit),
                label: const Text('বায়োডাটা সম্পাদনা করুন'),
              ),

              if (status == 'pending') ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed:
                      isCancelling ? null : _cancelSubmission,
                  icon: isCancelling
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.cancel_outlined),
                  label: Text(
                    isCancelling
                        ? 'বাতিল করা হচ্ছে...'
                        : 'জমার অনুরোধ বাতিল করুন',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: Color(0xFF087B56),
        ),
      ),
    );
  }

  Widget _info(String title, dynamic value) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(
          value?.toString().isNotEmpty == true
              ? value.toString()
              : 'উল্লেখ নেই',
        ),
      ),
    );
  }
}
