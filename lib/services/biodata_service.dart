import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BiodataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('biodata');

  Future<void> submitBiodata({
    required String name,
    int? age,
    required String gender,
    required String district,
    required String upazila,
    required String education,
    required String profession,
    required String maritalStatus,
    String fatherName = '',
    String fatherProfession = '',
    String motherName = '',
    String motherProfession = '',
    String siblingsCount = '',
    String birthOrder = '',
    String familyFinancialCondition = '',
    String familyType = '',
    String jobType = '',
    String institution = '',
    String designation = '',
    String complexion = '',
    String height = '',
    String preferredPartner = '',
    String imageUrl = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (age != null && age < 18) {
      throw Exception('১৮ বছরের কম বয়সে বায়োডাটা জমা দেওয়া যাবে না।');
    }

    final data = <String, dynamic>{
      'userId': user.uid,
      'name': name.trim(),
      'gender': gender,
      'district': district,
      'upazila': upazila,
      'education': education.trim(),
      'profession': profession.trim(),
      'maritalStatus': maritalStatus,
      'fatherName': fatherName.trim(),
      'fatherProfession': fatherProfession.trim(),
      'motherName': motherName.trim(),
      'motherProfession': motherProfession.trim(),
      'siblingsCount': siblingsCount.trim(),
      'birthOrder': birthOrder.trim(),
      'familyFinancialCondition': familyFinancialCondition.trim(),
      'familyType': familyType.trim(),
      'jobType': jobType.trim(),
      'institution': institution.trim(),
      'designation': designation.trim(),
      'complexion': complexion.trim(),
      'height': height.trim(),
      'preferredPartner': preferredPartner.trim(),
      'imageUrl': imageUrl.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (age != null) {
      data['age'] = age;
    } else {
      data['age'] = FieldValue.delete();
    }

    await _collection.doc(user.uid).set(
      data,
      SetOptions(merge: true),
    );
  }

  Future<Map<String, dynamic>?> getMyBiodata() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _collection.doc(user.uid).get();
    return doc.data();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> approvedBiodata() {
    return _collection
        .where('status', isEqualTo: 'approved')
        .snapshots();
  }

  Future<void> updateMyBiodata({
    required String name,
    int? age,
    required String gender,
    required String district,
    required String upazila,
    required String education,
    required String profession,
    required String maritalStatus,
    String fatherName = '',
    String fatherProfession = '',
    String motherName = '',
    String motherProfession = '',
    String siblingsCount = '',
    String birthOrder = '',
    String familyFinancialCondition = '',
    String familyType = '',
    String jobType = '',
    String institution = '',
    String designation = '',
    String complexion = '',
    String height = '',
    String preferredPartner = '',
    String imageUrl = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (age != null && age < 18) {
      throw Exception('বয়স কমপক্ষে ১৮ বছর হতে হবে।');
    }

    final data = <String, dynamic>{
      'userId': user.uid,
      'name': name.trim(),
      'gender': gender,
      'district': district,
      'upazila': upazila,
      'education': education.trim(),
      'profession': profession.trim(),
      'maritalStatus': maritalStatus,
      'fatherName': fatherName.trim(),
      'fatherProfession': fatherProfession.trim(),
      'motherName': motherName.trim(),
      'motherProfession': motherProfession.trim(),
      'siblingsCount': siblingsCount.trim(),
      'birthOrder': birthOrder.trim(),
      'familyFinancialCondition': familyFinancialCondition.trim(),
      'familyType': familyType.trim(),
      'jobType': jobType.trim(),
      'institution': institution.trim(),
      'designation': designation.trim(),
      'complexion': complexion.trim(),
      'height': height.trim(),
      'preferredPartner': preferredPartner.trim(),
      'status': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (age != null) {
      data['age'] = age;
    } else {
      data['age'] = FieldValue.delete();
    }

    if (imageUrl.trim().isNotEmpty) {
      data['imageUrl'] = imageUrl.trim();
    }

    await _collection.doc(user.uid).update(data);
  }

  // শুধু নিজের অনুমোদনের অপেক্ষায় থাকা বায়োডাটা বাতিল
  Future<void> cancelMyPendingBiodata() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    final docRef = _collection.doc(user.uid);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('জমা দেওয়া বায়োডাটা পাওয়া যায়নি।');
    }

    if (snapshot.data()?['status']?.toString() != 'pending') {
      throw Exception(
        'শুধু অনুমোদনের অপেক্ষায় থাকা বায়োডাটা বাতিল করা যাবে।',
      );
    }

    await docRef.delete();
  }
}
