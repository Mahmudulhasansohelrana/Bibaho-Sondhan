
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

  @override
  void initState() {
    super.initState();
    loadBiodata();
  }

  void loadBiodata() {
    biodataFuture = BiodataService().getMyBiodata();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('আমার বায়োডাটা')),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: biodataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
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

          String statusText = 'অনুমোদনের অপেক্ষায়';
          if (status == 'approved') {
            statusText = 'অনুমোদিত';
          }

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
              const SizedBox(height: 16),
              _info('বায়োডাটার ধরন', data['gender']),
              _info('বয়স', '${data['age'] ?? '-'} বছর'),
              _info('জেলা', data['district']),
              _info('উপজেলা', data['upazila']),
              _info('শিক্ষাগত যোগ্যতা', data['education']),
              _info('পেশা', data['profession']),
              _info('বৈবাহিক অবস্থা', data['maritalStatus']),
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
            ],
          );
        },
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
