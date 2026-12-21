
import 'package:flutter/material.dart';
import '../services/biodata_service.dart';

class EditBiodataPage extends StatefulWidget {
  final Map<String, dynamic> data;

  const EditBiodataPage({super.key, required this.data});

  @override
  State<EditBiodataPage> createState() => _EditBiodataPageState();
}

class _EditBiodataPageState extends State<EditBiodataPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController age;
  late final TextEditingController district;
  late final TextEditingController upazila;
  late final TextEditingController education;
  late final TextEditingController profession;

  late String gender;
  late String marital;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    name = TextEditingController(text: d['name']?.toString() ?? '');
    age = TextEditingController(text: d['age']?.toString() ?? '');
    district = TextEditingController(text: d['district']?.toString() ?? '');
    upazila = TextEditingController(text: d['upazila']?.toString() ?? '');
    education = TextEditingController(text: d['education']?.toString() ?? '');
    profession = TextEditingController(text: d['profession']?.toString() ?? '');
    gender = d['gender']?.toString() ?? 'পাত্র';
    marital = d['maritalStatus']?.toString() ?? 'অবিবাহিত';
  }

  @override
  void dispose() {
    name.dispose();
    age.dispose();
    district.dispose();
    upazila.dispose();
    education.dispose();
    profession.dispose();
    super.dispose();
  }

  Widget field(TextEditingController c, String label,
      {bool required = false, bool number = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if (required && (v == null || v.trim().isEmpty)) {
            return '$label লিখুন';
          }
          if (number) {
            final n = int.tryParse(v?.trim() ?? '');
            if (n == null || n < 18) return 'বয়স কমপক্ষে ১৮ বছর হতে হবে';
          }
          return null;
        },
      ),
    );
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => saving = true);
    try {
      await BiodataService().updateMyBiodata(
        name: name.text,
        age: int.parse(age.text.trim()),
        gender: gender,
        district: district.text,
        upazila: upazila.text,
        education: education.text,
        profession: profession.text,
        maritalStatus: marital,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('তথ্য আপডেট হয়েছে। পুনরায় অনুমোদন প্রয়োজন।')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('আপডেট হয়নি: $e')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('বায়োডাটা সম্পাদনা')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: gender,
              decoration: const InputDecoration(labelText: 'বায়োডাটার ধরন'),
              items: ['পাত্র', 'পাত্রী']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (v) => setState(() => gender = v!),
            ),
            const SizedBox(height: 12),
            field(name, 'পূর্ণ নাম', required: true),
            field(age, 'বয়স', required: true, number: true),
            field(district, 'জেলা', required: true),
            field(upazila, 'উপজেলা', required: true),
            field(education, 'শিক্ষাগত যোগ্যতা'),
            field(profession, 'পেশা'),
            DropdownButtonFormField<String>(
              value: marital,
              decoration: const InputDecoration(labelText: 'বৈবাহিক অবস্থা'),
              items: ['অবিবাহিত', 'বিবাহিত', 'তালাকপ্রাপ্ত', 'বিধবা/বিপত্নীক']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (v) => setState(() => marital = v!),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'সংরক্ষণ হচ্ছে...' : 'পরিবর্তন সংরক্ষণ করুন'),
            ),
          ],
        ),
      ),
    );
  }
}
