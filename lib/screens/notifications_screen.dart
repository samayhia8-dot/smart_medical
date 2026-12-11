import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'الإشعارات',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF14295B),
        foregroundColor: Colors.white,
        actions: [
          if (uid != null)
            IconButton(
              icon: const Icon(Icons.done_all),
              tooltip: 'تحديد الكل كقروء',
              onPressed: () {
                NotificationService().markAllAsRead(uid);
              },
            ),
        ],
      ),
      backgroundColor: const Color(0xFFF4F8FC),
      body: uid == null
          ? const Center(child: Text('يرجى تسجيل الدخول أولاً'))
          : StreamBuilder<List<DocumentSnapshot<Map<String, dynamic>>>>(
              stream: NotificationService().getUserNotificationsStream(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF1AA6B0),
                    ),
                  );
                }

                final docs = snapshot.data ?? [];

                if (docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          size: 70,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'لا توجد إشعارات حتى الآن',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() ?? {};
                    final isRead = data['isRead'] == true;
                    final type = data['type'] ?? 'general';
                    final title = data['title'] ?? 'إشعار جديد';
                    final body = data['body'] ?? '';
                    final Timestamp? time = data['createdAt'] as Timestamp?;

                    IconData icon;
                    Color iconColor;

                    switch (type) {
                      case 'post':
                        icon = Icons.article;
                        iconColor = const Color(0xFF1AA6B0);
                        break;
                      case 'medication':
                        icon = Icons.medication_liquid;
                        iconColor = Colors.orange;
                        break;
                      case 'chat':
                        icon = Icons.chat;
                        iconColor = const Color(0xFF0A5BA5);
                        break;
                      default:
                        icon = Icons.notifications;
                        iconColor = const Color(0xFF1AA6B0);
                    }

                    return Card(
                      elevation: isRead ? 0 : 2,
                      color: isRead ? Colors.white : const Color(0xFFE8F6F8),
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isRead
                              ? Colors.grey.shade200
                              : const Color(0xFF1AA6B0).withValues(alpha: 0.4),
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: iconColor.withValues(alpha: 0.15),
                          child: Icon(icon, color: iconColor),
                        ),
                        title: Text(
                          title,
                          style: TextStyle(
                            fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              body,
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontSize: 13,
                              ),
                            ),
                            if (time != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _formatTimestamp(time),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ],
                        ),
                        trailing: !isRead
                            ? Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1AA6B0),
                                  shape: BoxShape.circle,
                                ),
                              )
                            : null,
                        onTap: () {
                          try {
                            doc.reference.update({'isRead': true});
                          } catch (_) {}

                          if (type == 'chat') {
                            Navigator.pushNamed(context, '/messages');
                          } else if (type == 'post') {
                            Navigator.pushNamed(context, '/PatientPosts');
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'م' : 'ص';
    return '${date.day}/${date.month}/${date.year} $hour:$minute $period';
  }
}
