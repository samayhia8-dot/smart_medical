import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';

class UserIdWidget extends StatelessWidget {
  final String collectionName;

  const UserIdWidget({
    super.key,
    required this.collectionName,
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection(collectionName)
          .doc(uid)
          .get(),

      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CircularProgressIndicator();
        }

        final data =
        snapshot.data?.data() as Map<String, dynamic>?;

        final userId = data?['uid'] ?? uid;

        return Row(
          children: [
            const Icon(Icons.badge_outlined),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                'ID: $userId',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(
                    text: 'My Healix ID is: $userId',
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}