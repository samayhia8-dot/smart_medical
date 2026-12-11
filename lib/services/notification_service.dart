import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  StreamSubscription? _incomingNotifsSub;
  StreamSubscription? _chatNotifsSub;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();
    } catch (_) {}

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const settings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(settings: settings);

    const channel = AndroidNotificationChannel(
      'healix_notifications_channel',
      'Healix Notifications',
      description: 'Notifications for Healix App',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
      try {
        await androidPlugin.requestNotificationsPermission();
      } catch (_) {}
    }

    try {
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}

    _messaging.onRegistered.listen((token) {
      _saveTokenToFirestore(token);
    });

    await saveToken();

    // الاستماع لحالة تسجيل الدخول لتفعيل الاستماع المباشر للإشعارات والشات
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        startListeningToUserNotifications();
        startListeningToUserChats();
        saveToken();
      } else {
        _incomingNotifsSub?.cancel();
        _chatNotifsSub?.cancel();
      }
    });

    FirebaseMessaging.onMessage.listen((message) async {
      final notification = message.notification;
      if (notification == null) return;

      await showLocalNotification(
        id: message.hashCode,
        title: notification.title ?? 'Healix',
        body: notification.body ?? 'إشعار جديد',
      );
    });

    _isInitialized = true;
  }

  /// الاستماع اللحظي لمحادثات الشات لإظهار إشعار منبثق فوري أعلى الشاشة دون تكرار
  void startListeningToUserChats() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _chatNotifsSub?.cancel();

    bool isInitial = true;
    _chatNotifsSub = _firestore
        .collection('chats')
        .where('participants', arrayContains: uid)
        .snapshots()
        .listen((snapshot) {
      if (isInitial) {
        isInitial = false;
        return;
      }

      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          final data = change.doc.data();
          if (data != null) {
            final lastSenderId = data['lastSenderId'];
            final lastMessage = data['lastMessage'] ?? 'رسالة جديدة';
            final patientName = data['patientName'] ?? 'المريض';
            final doctorName = data['doctorName'] ?? 'الطبيب';

            // إذا كان المرسل هو الشخص الآخر (وليس المستخدم الحالي)
            if (lastSenderId != null && lastSenderId != uid) {
              final senderName =
                  (lastSenderId == data['doctorId']) ? doctorName : patientName;

              final title = 'رسالة جديدة من $senderName 💬';
              final body = lastMessage.toString();

              // إظهار الإشعار المنبثق فوق الشاشة فقط (دون إعادة حفظ لتجنب التكرار)
              showLocalNotification(
                id: change.doc.id.hashCode.abs(),
                title: title,
                body: body,
              );
            }
          }
        }
      }
    }, onError: (e) {
      debugPrint('Chat listener error: $e');
    });
  }

  /// الاستماع اللحظي لإشعارات المستلم
  void startListeningToUserNotifications() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _incomingNotifsSub?.cancel();

    bool isInitial = true;
    _incomingNotifsSub = getUserNotificationsStream(uid).listen((docs) {
      if (isInitial) {
        isInitial = false;
        return;
      }

      for (var doc in docs) {
        final data = doc.data() ?? {};
        final isRead = data['isRead'] == true;
        final title = data['title'] ?? 'إشعار جديد';
        final body = data['body'] ?? '';

        if (!isRead) {
          showLocalNotification(
            id: doc.id.hashCode.abs(),
            title: title,
            body: body,
          );
        }
      }
    });
  }

  /// إظهار إشعار محلي منبثق فوق الشاشة
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'healix_notifications_channel',
            'Healix Notifications',
            channelDescription: 'Notifications for Healix App',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error showing local notification: $e');
    }
  }

  /// stream موحد ومدمج للإشعارات مع منع التكرار تماما (Content & ID Deduplication)
  Stream<List<DocumentSnapshot<Map<String, dynamic>>>> getUserNotificationsStream(String uid) {
    late StreamController<List<DocumentSnapshot<Map<String, dynamic>>>> controller;
    Map<String, DocumentSnapshot<Map<String, dynamic>>> allDocs = {};

    void emitMerged() {
      final Map<String, DocumentSnapshot<Map<String, dynamic>>> uniqueMap = {};

      for (var doc in allDocs.values) {
        final data = doc.data();
        if (data == null) continue;

        final title = (data['title'] ?? '').toString();
        final body = (data['body'] ?? '').toString();
        final Timestamp? time = data['createdAt'] as Timestamp?;
        final timeKey = time != null ? '${time.seconds ~/ 60}' : '';
        final uniqueKey = '${title}_${body}_$timeKey';

        if (!uniqueMap.containsKey(uniqueKey)) {
          uniqueMap[uniqueKey] = doc;
        }
      }

      final list = uniqueMap.values.toList();
      list.sort((a, b) {
        final dataA = a.data() ?? {};
        final dataB = b.data() ?? {};

        dynamic tAData = dataA['createdAt'];
        dynamic tBData = dataB['createdAt'];

        DateTime dtA = DateTime.now();
        DateTime dtB = DateTime.now();

        if (tAData is Timestamp) {
          dtA = tAData.toDate();
        } else if (tAData is DateTime) {
          dtA = tAData;
        }

        if (tBData is Timestamp) {
          dtB = tBData.toDate();
        } else if (tBData is DateTime) {
          dtB = tBData;
        }

        return dtB.compareTo(dtA);
      });

      if (!controller.isClosed) {
        controller.add(list);
      }
    }

    StreamSubscription? sub1;
    StreamSubscription? sub2;
    StreamSubscription? sub3;
    StreamSubscription? sub4;

    controller = StreamController<List<DocumentSnapshot<Map<String, dynamic>>>>.broadcast(
      onListen: () {
        emitMerged();

        sub1 = _firestore
            .collection('patients')
            .doc(uid)
            .collection('notifications')
            .snapshots()
            .listen(
              (snap) {
                for (var doc in snap.docs) {
                  allDocs[doc.id] = doc;
                }
                emitMerged();
              },
              onError: (_) => emitMerged(),
            );

        sub2 = _firestore
            .collection('doctors')
            .doc(uid)
            .collection('notifications')
            .snapshots()
            .listen(
              (snap) {
                for (var doc in snap.docs) {
                  allDocs[doc.id] = doc;
                }
                emitMerged();
              },
              onError: (_) => emitMerged(),
            );

        sub3 = _firestore
            .collection('notifications')
            .where('userId', isEqualTo: uid)
            .snapshots()
            .listen(
              (snap) {
                for (var doc in snap.docs) {
                  allDocs[doc.id] = doc;
                }
                emitMerged();
              },
              onError: (_) => emitMerged(),
            );

        sub4 = _firestore
            .collection('notifications')
            .where('type', isEqualTo: 'post')
            .snapshots()
            .listen(
              (snap) {
                for (var doc in snap.docs) {
                  allDocs[doc.id] = doc;
                }
                emitMerged();
              },
              onError: (_) => emitMerged(),
            );
      },
      onCancel: () {
        sub1?.cancel();
        sub2?.cancel();
        sub3?.cancel();
        sub4?.cancel();
      },
    );

    return controller.stream;
  }

  /// 1. إرسال إشعار فريد وتخزينه في مكان واحد بدون تكرار
  Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    String? notifId,
    Map<String, dynamic>? data,
  }) async {
    final id = notifId ?? _firestore.collection('notifications').doc().id;

    final notifData = {
      'userId': userId,
      'title': title,
      'body': body,
      'type': type,
      'data': data ?? {},
      'isRead': false,
      'createdAt': Timestamp.now(),
    };

    try {
      final patientDoc = await _firestore.collection('patients').doc(userId).get();
      if (patientDoc.exists) {
        await _firestore
            .collection('patients')
            .doc(userId)
            .collection('notifications')
            .doc(id)
            .set(notifData, SetOptions(merge: true));
      } else {
        await _firestore
            .collection('doctors')
            .doc(userId)
            .collection('notifications')
            .doc(id)
            .set(notifData, SetOptions(merge: true));
      }
    } catch (_) {
      try {
        await _firestore
            .collection('notifications')
            .doc(id)
            .set(notifData, SetOptions(merge: true));
      } catch (_) {}
    }

    // إشعار محلي فوري
    if (userId == FirebaseAuth.instance.currentUser?.uid) {
      await showLocalNotification(
        id: id.hashCode.abs(),
        title: title,
        body: body,
      );
    }
  }

  /// 2. إشعارات منشورات الأطباء لجميع المرضى وللطبيب نفسه
  Future<void> notifyAllPatientsAboutNewPost({
    required String doctorName,
    required String postTitle,
  }) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final postId = 'post_${DateTime.now().millisecondsSinceEpoch}';

    // 1. إشعارات للطبيب نفسه تؤكد النشر
    if (currentUid != null) {
      await sendNotification(
        userId: currentUid,
        title: 'تم نشر المنشور بنجاح 🚀',
        body: 'تم نشر منشورك: "$postTitle"',
        type: 'post',
        notifId: '${postId}_doctor',
      );
    }

    // 2. إشعار عام في الفايرستور يصل لجميع المرضى
    try {
      await _firestore.collection('notifications').doc(postId).set({
        'userId': 'all_patients',
        'title': 'منشور طبي جديد 🩺',
        'body': 'نشر د. $doctorName منشوراً جديداً: "$postTitle"',
        'type': 'post',
        'isRead': false,
        'createdAt': Timestamp.now(),
      }, SetOptions(merge: true));
    } catch (_) {}

    // 3. إرسال إشعار لكل مريض
    try {
      final snapshot = await _firestore.collection('patients').get();

      for (var doc in snapshot.docs) {
        if (doc.id != currentUid) {
          await sendNotification(
            userId: doc.id,
            title: 'منشور طبي جديد 🩺',
            body: 'نشر د. $doctorName منشوراً جديداً: "$postTitle"',
            type: 'post',
            notifId: '${postId}_${doc.id}',
          );
        }
      }
    } catch (e) {
      debugPrint('Error notifying individual patients: $e');
    }
  }

  /// 3. إشعار عند إرسال رسالة شات جديدة
  Future<void> notifyChatReceiver({
    required String receiverId,
    required String senderName,
    required String messageText,
    String? messageId,
  }) async {
    await sendNotification(
      userId: receiverId,
      title: 'رسالة جديدة من $senderName 💬',
      body: messageText.isNotEmpty ? messageText : 'أرسل لك ملفاً/مرفقاً',
      type: 'chat',
      notifId: messageId,
    );
  }

  /// 4. جدولة تذكير بموعد الدواء
  Future<void> scheduleMedicationReminder({
    required String medicationId,
    required String medicationName,
    required DateTime scheduledDate,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await sendNotification(
      userId: uid,
      title: 'تذكير موعد الدواء ⏰',
      body: 'حان الآن موعد تناول دواء: $medicationName',
      type: 'medication',
      notifId: 'med_$medicationId',
      data: {'medicationId': medicationId},
    );

    final notifId = medicationId.hashCode.abs();

    if (scheduledDate.isAfter(DateTime.now())) {
      try {
        final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

        await _localNotifications.zonedSchedule(
          id: notifId,
          title: 'تذكير موعد الدواء ⏰',
          body: 'حان الآن موعد تناول دواء: $medicationName',
          scheduledDate: tzScheduledDate,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'healix_medication_channel',
              'Healix Medication Reminders',
              channelDescription: 'Reminders for medication doses',
              importance: Importance.max,
              priority: Priority.high,
              playSound: true,
              enableVibration: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (e) {
        debugPrint('Error scheduling zoned notification: $e');
      }
    }
  }

  /// 5. تحديد كل الإشعارات كـ "مقروءة"
  Future<void> markAllAsRead(String uid) async {
    try {
      final batch = _firestore.batch();

      try {
        final pNotifs = await _firestore
            .collection('patients')
            .doc(uid)
            .collection('notifications')
            .where('isRead', isEqualTo: false)
            .get();
        for (var doc in pNotifs.docs) {
          batch.update(doc.reference, {'isRead': true});
        }
      } catch (_) {}

      try {
        final dNotifs = await _firestore
            .collection('doctors')
            .doc(uid)
            .collection('notifications')
            .where('isRead', isEqualTo: false)
            .get();
        for (var doc in dNotifs.docs) {
          batch.update(doc.reference, {'isRead': true});
        }
      } catch (_) {}

      try {
        final gNotifs = await _firestore
            .collection('notifications')
            .where('userId', isEqualTo: uid)
            .where('isRead', isEqualTo: false)
            .get();
        for (var doc in gNotifs.docs) {
          batch.update(doc.reference, {'isRead': true});
        }
      } catch (_) {}

      await batch.commit();
    } catch (e) {
      debugPrint('Error marking notifications read: $e');
    }
  }

  Future<void> saveToken() async {
    try {
      await _messaging.register();
    } catch (_) {}
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final uid = user.uid;

    try {
      final patientRef = _firestore.collection('patients').doc(uid);
      final doctorRef = _firestore.collection('doctors').doc(uid);

      final patient = await patientRef.get();
      if (patient.exists) {
        await patientRef.set({
          'fcmTokens': FieldValue.arrayUnion([token]),
        }, SetOptions(merge: true));
        return;
      }

      final doctor = await doctorRef.get();
      if (doctor.exists) {
        await doctorRef.set({
          'fcmTokens': FieldValue.arrayUnion([token]),
        }, SetOptions(merge: true));
      }
    } catch (_) {}
  }
}
