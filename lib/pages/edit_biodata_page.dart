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

  late final TextEditingController fatherName;
  late final TextEditingController fatherProfession;
  late final TextEditingController motherName;
  late final TextEditingController motherProfession;
  late final TextEditingController siblingsCount;
  late final TextEditingController birthOrder;
  late final TextEditingController familyFinancialCondition;
  late final TextEditingController institution;
  late final TextEditingController designation;
  late final TextEditingController complexion;
  late final TextEditingController height;
  late final TextEditingController preferredPartner;

  late String gender;
  late String marital;
  late String familyType;
  late String jobType;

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

    fatherName = TextEditingController(text: d['fatherName']?.toString() ?? '');
    fatherProfession = TextEditingController(text: d['fatherProfession']?.toString() ?? '');
    motherName = TextEditingController(text: d['motherName']?.toString() ?? '');
    motherProfession = TextEditingController(text: d['motherProfession']?.toString() ?? '');
    siblingsCount = TextEditingController(text: d['siblingsCount']?.toString() ?? '');
    birthOrder = TextEditingController(text: d['birthOrder']?.toString() ?? '');
    familyFinancialCondition = TextEditingController(text: d['familyFinancialCondition']?.toString() ?? '');
    institution = TextEditingController(text: d['institution']?.toString() ?? '');
    designation = TextEditingController(text: d['designation']?.toString() ?? '');
    complexion = TextEditingController(text: d['complexion']?.toString() ?? '');
    height = TextEditingController(text: d['height']?.toString() ?? '');
    preferredPartner = TextEditingController(text: d['preferredPartner']?.toString() ?? '');

    gender = d['gender']?.toString() ?? 'পাত্র';
    marital = d['maritalStatus']?.toString() ?? 'অবিবাহিত';
    familyType = d['familyType']?.toString() ?? 'একক পরিবার';
    jobType = d['jobType']?.toString() ?? 'অন্যান্য';
  }

  @override
  void dispose() {
    name.dispose();
    age.dispose();
    district.dispose();
    upazila.dispose();
    education.dispose();
    profession.dispose();
    fatherName.dispose();
    fatherProfession.dispose();
    motherName.dispose();
    motherProfession.dispose();
    siblingsCount.dispose();
    birthOrder.dispose();
    familyFinancialCondition.dispose();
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
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if (required && (v == null || v.trim().isEmpty)) {
            return '$label লিখুন';
          }

          if (label == 'বয়স (ঐচ্ছিক)' &&
              v != null &&
              v.trim().isNotEmpty) {
            final parsedAge = int.tryParse(v.trim());

            if (parsedAge == null) {
              return 'সঠিক বয়স লিখুন';
            }

            if (parsedAge < 18) {
              return 'বয়স কমপক্ষে ১৮ বছর হতে হবে';
            }
          }

          return null;
        },
      ),
    );
  }

  Widget dropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: items.contains(value) ? value : items.first,
        decoration: InputDecoration(labelText: label),
        items: items
            .map((v) => DropdownMenuItem(value: v, child: Text(v)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;

    final parsedAge = age.text.trim().isEmpty
        ? null
        : int.tryParse(age.text.trim());

    setState(() => saving = true);

    try {
      await BiodataService().updateMyBiodata(
        name: name.text,
        age: parsedAge,
        gender: gender,
        district: district.text,
        upazila: upazila.text,
        education: education.text,
        profession: profession.text,
        maritalStatus: marital,
        fatherName: fatherName.text,
        fatherProfession: fatherProfession.text,
        motherName: motherName.text,
        motherProfession: motherProfession.text,
        siblingsCount: siblingsCount.text,
        birthOrder: birthOrder.text,
        familyFinancialCondition: familyFinancialCondition.text,
        familyType: familyType,
        jobType: jobType,
        institution: institution.text,
        designation: designation.text,
        complexion: complexion.text,
        height: height.text,
        preferredPartner: preferredPartner.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('তথ্য আপডেট হয়েছে। পুনরায় অনুমোদন প্রয়োজন।'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('আপডেট হয়নি: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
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
            const Text(
              'ব্যক্তিগত তথ্য',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            dropdown(
              'বায়োডাটার ধরন',
              gender,
              ['পাত্র', 'পাত্রী'],
              (v) => setState(() => gender = v!),
            ),
            field(name, 'পূর্ণ নাম', required: true),
            field(age, 'বয়স (ঐচ্ছিক)', number: true),
            field(district, 'জেলা', required: true),
            field(upazila, 'উপজেলা', required: true),
            field(education, 'শিক্ষাগত যোগ্যতা'),
            field(profession, 'পেশা'),
            dropdown(
              'বৈবাহিক অবস্থা',
              marital,
              ['অবিবাহিত', 'বিবাহিত', 'তালাকপ্রাপ্ত', 'বিধবা/বিপত্নীক'],
              (v) => setState(() => marital = v!),
            ),
            field(complexion, 'গায়ের রং'),
            field(height, 'উচ্চতা (যেমন: ৫ ফুট ৬ ইঞ্চি)'),

            const Divider(height: 30),
            const Text(
              'পারিবারিক তথ্য',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            field(fatherName, 'বাবার নাম'),
            field(fatherProfession, 'বাবার পেশা'),
            field(motherName, 'মায়ের নাম'),
            field(motherProfession, 'মায়ের পেশা'),
            field(siblingsCount, 'ভাই-বোনের সংখ্যা'),
            field(birthOrder, 'পরিবারে আপনার অবস্থান (যেমন: ২য় সন্তান)'),
            field(familyFinancialCondition, 'পারিবারিক আর্থিক অবস্থা'),
            dropdown(
              'পরিবারের ধরন',
              familyType,
              ['একক পরিবার', 'যৌথ পরিবার'],
              (v) => setState(() => familyType = v!),
            ),

            const Divider(height: 30),
            const Text(
              'পেশাগত তথ্য',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            dropdown(
              'চাকরি/কাজের ধরন',
              jobType,
              ['সরকারি', 'বেসরকারি', 'স্বায়ত্তশাসিত', 'ব্যবসা', 'ফ্রিল্যান্সিং', 'অন্যান্য'],
              (v) => setState(() => jobType = v!),
            ),
            field(institution, 'প্রতিষ্ঠানের নাম'),
            field(designation, 'পদবি'),

            const Divider(height: 30),
            const Text(
              'পছন্দ ও প্রত্যাশা',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            field(
              preferredPartner,
              'কেমন পাত্র/পাত্রী চান? বিস্তারিত লিখুন',
              lines: 4,
            ),

            const SizedBox(height: 20),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(
                saving ? 'সংরক্ষণ হচ্ছে...' : 'পরিবর্তন সংরক্ষণ করুন',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
