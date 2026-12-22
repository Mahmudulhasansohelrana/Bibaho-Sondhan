
import 'package:flutter/material.dart';
import '../services/safety_service.dart';

class BlockedUsersPage extends StatelessWidget {
  const BlockedUsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final safetyService = SafetyService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ব্লক করা সদস্য'),
        backgroundColor: const Color(0xFF087B56),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder(
        stream: safetyService.blockedUsers(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('তালিকা লোড করা যায়নি।'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Text('আপনি কাউকে ব্লক করেননি।'),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final targetUid = doc.id;

              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  leading: const Icon(
                    Icons.block,
                    color: Colors.red,
                  ),
                  title: Text('সদস্য আইডি: $targetUid'),
                  trailing: TextButton(
                    onPressed: () async {
                      try {
                        await safetyService.unblockUser(
                          targetUid: targetUid,
                        );

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('সদস্যকে আনব্লক করা হয়েছে।'),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('সমস্যা: $e')),
                          );
                        }
                      }
                    },
                    child: const Text('আনব্লক'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
