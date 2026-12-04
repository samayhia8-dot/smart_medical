import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../Model/api_model.dart';

class PostsInteractions {
  final db = FirebaseFirestore.instance;

  String getUid() {
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  String postId(String url) {
    return url.replaceAll('/', '_');
  }

  Future<List<PostModel>> addInteractions(List<PostModel> posts) async {
    final uid = getUid();
    if (uid.isEmpty || posts.isEmpty) return posts;

    try {
      final futures = posts.map((post) async {
        try {
          final doc = await db.collection('posts').doc(postId(post.id)).get();
          if (doc.exists && doc.data() != null) {
            final data = doc.data()!;
            List likedBy = (data['likedBy'] as List?) ?? [];
            int commentsCount = (data['commentsCount'] as num?)?.toInt() ?? 0;
            return post.copyWith(
              likesCount: likedBy.length,
              commentsCount: commentsCount,
              isLikedByMe: likedBy.contains(uid),
            );
          }
        } catch (_) {}
        return post;
      });

      return await Future.wait(futures);
    } catch (e) {
      print('>>> firestore error: $e');
      return posts;
    }
  }

  Future<void> toggleLike(String url) async {
    final uid = getUid();
    if (uid.isEmpty) return;

    final ref = db.collection('posts').doc(postId(url));
    final doc = await ref.get();

    List likedBy = [];
    int commentsCount = 0;

    if (doc.exists && doc.data() != null) {
      final data = doc.data()!;
      likedBy = List.from((data['likedBy'] as List?) ?? []);
      commentsCount = (data['commentsCount'] as num?)?.toInt() ?? 0;
    }

    if (likedBy.contains(uid)) {
      likedBy.remove(uid);
    } else {
      likedBy.add(uid);
    }

    await ref.set({
      'likedBy': likedBy,
      'commentsCount': commentsCount,
    });
  }

  Future<void> addComment(String url, String text) async {
    final uid = getUid();
    if (uid.isEmpty) return;

    final ref = db.collection('posts').doc(postId(url));
    final name = await getUserName();

    await ref.collection('comments').add({
      'userId': uid,
      'userName': name,
      'text': text,
      'time': DateTime.now(),
    });

    final doc = await ref.get();

    List likedBy = [];
    int commentsCount = 0;

    if (doc.exists && doc.data() != null) {
      final data = doc.data()!;
      likedBy = List.from((data['likedBy'] as List?) ?? []);
      commentsCount = (data['commentsCount'] as num?)?.toInt() ?? 0;
    }

    await ref.set({
      'likedBy': likedBy,
      'commentsCount': commentsCount + 1,
    });
  }

  Future<String> getUserName() async {
    final uid = getUid();
    if (uid.isEmpty) return 'User';

    try {
      final doctor = await db.collection('doctors').doc(uid).get();
      if (doctor.exists && doctor.data() != null) {
        return (doctor.data()!['fullName'] ?? 'Doctor').toString();
      }

      final patient = await db.collection('patients').doc(uid).get();
      if (patient.exists && patient.data() != null) {
        return (patient.data()!['fullName'] ?? 'Patient').toString();
      }
    } catch (_) {}

    return 'User';
  }

  Future<List<Map<String, dynamic>>> getComments(String url) async {
    try {
      final snapshot = await db
          .collection('posts')
          .doc(postId(url))
          .collection('comments')
          .orderBy('time')
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addDoctorPost(String title, String text) async {
    final uid = getUid();
    if (uid.isEmpty) return;

    final doctor = await db.collection('doctors').doc(uid).get();
    if (!doctor.exists || doctor.data() == null) return;

    await db.collection('doctorPosts').add({
      'doctorId': uid,
      'doctorName': doctor.data()!['fullName'] ?? 'Doctor',
      'specialization': doctor.data()!['specialization'] ?? 'Specialist',
      'title': title,
      'text': text,
      'time': DateTime.now(),
    });
  }

  Future<List<PostModel>> getDoctorPosts() async {
    try {
      final snapshot = await db
          .collection('doctorPosts')
          .orderBy('time', descending: true)
          .limit(20)
          .get();

      List<PostModel> posts = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        DateTime publishedAt = DateTime.now();
        if (data['time'] != null) {
          if (data['time'] is Timestamp) {
            publishedAt = (data['time'] as Timestamp).toDate();
          } else if (data['time'] is String) {
            publishedAt = DateTime.tryParse(data['time']) ?? DateTime.now();
          }
        }

        posts.add(PostModel(
          id: 'doctor_${doc.id}',
          title: (data['title'] ?? '').toString(),
          description: (data['text'] ?? data['description'] ?? '').toString(),
          imageUrl: (data['imageUrl'] ?? '').toString(),
          publishedAt: publishedAt,
          sourceName: (data['doctorName'] ?? 'Doctor').toString(),
          isDoctorPost: true,
          specialization: (data['specialization'] ?? 'Specialist').toString(),
        ));
      }

      return posts;
    } catch (e) {
      print('getDoctorPosts error: $e');
      return [];
    }
  }
}
