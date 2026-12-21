import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/favorite_service.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('পছন্দের তালিকা')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FavoriteService().getFavorites(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('তথ্য আনতে সমস্যা হয়েছে। লগইন যাচাই করুন।'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final favorites = snapshot.data?.docs ?? [];

          if (favorites.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.favorite_border, size: 60, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('এখনো কোনো বায়োডাটা পছন্দের তালিকায় যোগ করেননি।'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final biodataId =
                  favorites[index].data()['biodataId']?.toString() ?? '';

              return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                future: FirebaseFirestore.instance
                    .collection('biodata')
                    .doc(biodataId)
                    .get(),
                builder: (context, profileSnapshot) {
                  if (!profileSnapshot.hasData ||
                      !profileSnapshot.data!.exists) {
                    return const SizedBox.shrink();
                  }

                  final data = profileSnapshot.data!.data()!;

                  if (data['status'] != 'approved') {
                    return const SizedBox.shrink();
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text(data['name'] ?? 'নাম উল্লেখ নেই'),
                      subtitle: Text(
                        '${data['age'] ?? '-'} বছর • '
                        '${data['district'] ?? ''}, '
                        '${data['upazila'] ?? ''}\n'
                        'শিক্ষা: ${data['education'] ?? 'উল্লেখ নেই'}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.favorite,
                          color: Colors.red,
                        ),
                        onPressed: () async {
                          await FavoriteService()
                              .removeFavorite(biodataId);
                        },
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
