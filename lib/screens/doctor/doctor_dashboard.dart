import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_medication_system/screens/Id.dart';
import 'package:smart_medication_system/screens/chat_screen.dart';

import 'doctor_translator.dart';

const kTeal = Color(0xFF009C9C);
const kBlue = Color(0xFF0A5BA5);
const kBg = Color(0xFFF2FCFC);

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  ImageProvider _parseAvatar(String imageUrl) {
    if (imageUrl.startsWith('data:image')) {
      final cleanBase64 = imageUrl.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '');
      return MemoryImage(base64Decode(cleanBase64));
    } else if (imageUrl.startsWith('http')) {
      return NetworkImage(imageUrl);
    }
    return const AssetImage('assets/images/male_doctor.png');
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          // child: Column(
          //   children: [
          //     _header(),
          //     const SizedBox(height: 12),
          //     const UserIdWidget(
          //       collectionName: 'doctors',
          //     ),
          //     _welcomeCard(),
          //     const SizedBox(height: 12),
          //     if (uid.isNotEmpty) _statsRow(uid),
          //     const SizedBox(height: 14),
          //     _appointmentsCard(),
          //     const SizedBox(height: 14),
          //     _quickActionsCard(),
          //     const SizedBox(height: 14),
          //   ],
          // ),
          child: Column(
            children: [
              _header(),
              const SizedBox(height: 12),
              const UserIdWidget(
                collectionName: 'doctors',
              ),
              _welcomeCard(),
              const SizedBox(height: 12),
              if (uid.isNotEmpty) _statsRow(uid),
              const SizedBox(height: 14),
              _appointmentsCard(),
              const SizedBox(height: 14), // مسافة فاصلة أنيقة

              // ----------------- استدعاء قائمة مرضاي هنا -----------------
              if (uid.isNotEmpty) _myPatientsCard(uid),

              const SizedBox(height: 14),
              _quickActionsCard(),
              const SizedBox(height: 14),
            ],
          ),

        ),
      ),
    );
  }

  Widget _header() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Row(
        children: [
          Image.asset('assets/images/7c2f57a9-2c62-48d5-8175-fdd5e2cbd353(1).png', height: 55),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Healix',
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold, color: kTeal)),
                Text('app_tagline'.tr(),
                    style: const TextStyle(fontSize: 12, color: kTeal)),
              ],
            ),
          ),
        ],
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('doctors').doc(uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        final imageUrl = (data['imageUrl'] ?? data['profileImageUrl'] ?? '').toString();
        final photo = _parseAvatar(imageUrl);

        return Row(
          children: [
            Image.asset('assets/images/7c2f57a9-2c62-48d5-8175-fdd5e2cbd353(1).png', height: 55),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Healix',
                      style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold, color: kTeal)),
                  Text('app_tagline'.tr(),
                      style: const TextStyle(fontSize: 12, color: kTeal)),
                ],
              ),
            ),
            Stack(
              children: const [
                Icon(Icons.notifications_none, size: 30, color: kBlue),
                Positioned(
                  right: 4,
                  top: 2,
                  child: CircleAvatar(radius: 4.5, backgroundColor: Colors.redAccent),
                ),
              ],
            ),
            const SizedBox(width: 12),
            CircleAvatar(
              radius: 24,
              backgroundImage: photo,
            ),
          ],
        );
      },
    );
  }

  Widget _welcomeCard() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return const SizedBox();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('doctors').doc(uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        final name = (data['fullName'] ?? '').toString();
        final specialty = (data['specialization'] ?? '').toString();
        final imageUrl = (data['imageUrl'] ?? data['profileImageUrl'] ?? '').toString();
        final photo = _parseAvatar(imageUrl);



        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [kTeal, Color(0xFF3DBFC4)]),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: Colors.white,
                child: CircleAvatar(radius: 44, backgroundImage: photo),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                       Row(
                        children: [
                          // Text(''.tr(),
                          //     style: const TextStyle(color: Colors.white, fontSize: 14)),
                          //
                          // SizedBox(width: 200,),
                          // IconButton(onPressed: (){}, icon: Icon(Icons.share,size: 25,color: Colors.white,),)
                        ],
                      ),

                     SizedBox(height: 4),
                    'Dr. $name'.trApi(
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    Text('welcome_sub'.tr(),
                        style: const TextStyle(color: Colors.white, fontSize: 11)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${'specialty_label'.tr()}: ',
                              style: const TextStyle(
                                  color: kTeal,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                          specialty.trApi(
                              style: const TextStyle(
                                  color: kTeal,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statsRow(String uid) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('doctors').doc(uid).snapshots(),
      builder: (context, doctorSnap) {
        final doctorData = doctorSnap.data?.data() ?? {};
        final rating = (doctorData['rating'] ?? '4.8').toString();
        final reviewsCount = (doctorData['reviewsCount'] ?? doctorData['reviews'] ?? '32').toString();

        // فحص كولكشن الارتباط الفعلي لمعرفة عدد المرضى الحقيقيين المرتبطين بهذا الطبيب حالياً
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('doctor_pationet')
              .where('doctirID', isEqualTo: uid)
              .snapshots(),
          builder: (context, patientSnap) {
            final patientDocs = patientSnap.data?.docs ?? [];
            final totalPatients = patientDocs.length;

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('appointments')
                  .where('doctorId', isEqualTo: uid)
                  .snapshots(),
              builder: (context, apptSnap) {
                final apptDocs = apptSnap.data?.docs ?? [];
                final totalAppts = apptDocs.length;

                int upcomingCount = 0;
                for (var doc in apptDocs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final status = (data['status'] ?? '').toString();
                  if (status != 'Completed' && status != 'Cancelled') {
                    upcomingCount++;
                  }
                }

                return Row(
                  children: [
                    _statCard(
                        Icons.people_outline,
                        'total_patients'.tr(),
                        '$totalPatients',
                        '$totalPatients ${'registered'.tr()}'),
                    const SizedBox(width: 8),
                    _statCard(
                        Icons.event_available,
                        "todays_appointments".tr(),
                        '$totalAppts',
                        '$upcomingCount ${'upcoming'.tr()}'),
                    const SizedBox(width: 8),
                    _statCard(
                        Icons.star,
                        'average_rating'.tr(),
                        rating,
                        '$reviewsCount ${'reviews'.tr()}'),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }


  Widget _myPatientsCard(String uid) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people_alt_outlined, color: kTeal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'my_patients'.tr(),
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: kBlue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('doctor_pationet')
                .where('doctirID', isEqualTo: uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator(color: kTeal)));
              }

              final connectionDocs = snapshot.data?.docs ?? [];

              if (connectionDocs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Center(
                    child: Text(
                      'no_patients_yet'.tr(),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                );
              }

              return SizedBox(
                height: 180,
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: connectionDocs.length,
                  itemBuilder: (context, index) {
                    final data = connectionDocs[index].data();
                    final patientId = (data['pationtID'] ?? data['patientID'] ?? data['pationtId'] ?? '').toString().trim();

                    if (patientId.isEmpty) return const SizedBox.shrink();

                    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance.collection('patients').doc(patientId).snapshots(),
                      builder: (context, patientSnap) {
                        if (patientSnap.connectionState == ConnectionState.waiting || !patientSnap.hasData || patientSnap.data?.data() == null) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: const Color(0xFFF4FAFA), borderRadius: BorderRadius.circular(14)),
                            child: const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: kTeal))),
                          );
                        }

                        final patientData = patientSnap.data!.data()!;
                        final patientName = (patientData['fullName'] ?? patientData['name'] ?? 'Patient').toString();
                        final imgUrl = (patientData['profileImageUrl'] ?? patientData['imageUrl'] ?? '').toString();

                        // تطبيق دالة الأفاتار اللوكل الذكية على صور المرضى هنا أيضاً
                        final ImageProvider patientPhoto = _parseAvatar(imgUrl);

                        final tagId = '#P-${patientId.substring(0, patientId.length > 5 ? 5 : patientId.length).toUpperCase()}';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8, left: 2, right: 2),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: const Color(0xFFF4FAFA),
                              borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: Colors.grey[200],
                                backgroundImage: patientPhoto, // عرض الصورة المصلحة للمريض
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      patientName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: kBlue, fontSize: 15),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          tagId,
                                          style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600),
                                        ),
                                        const SizedBox(width: 6),
                                        GestureDetector(
                                          onTap: () {
                                            Clipboard.setData(ClipboardData(text: patientId));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('${'id_copied'.tr().isNotEmpty ? 'id_copied'.tr() : 'تم نسخ معرف المريض بنجاح!'} 📋'),
                                                duration: const Duration(seconds: 2),
                                                backgroundColor: kTeal,
                                              ),
                                            );
                                          },
                                          child: Icon(Icons.copy, size: 14, color: kTeal.withOpacity(0.7)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ChatScreen(
                                        patientId: patientId,
                                        doctorId: uid,
                                        otherUserName: patientName,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.chat_bubble_outline, color: kTeal, size: 22),
                                tooltip: 'chat'.tr(),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }






  Widget _statCard(IconData icon, String title, String number, String sub) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFD4F1F1))),
        child: Column(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFE0F7F7),
              child: Icon(icon, color: kTeal),
            ),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.black54)),
            Text(number,
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.bold, color: kBlue)),
            sub.trApi(
                style: const TextStyle(fontSize: 11, color: kTeal)),
          ],
        ),
      ),
    );
  }


  Widget _appointmentsCard() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.event_available, color: kTeal),
              const SizedBox(width: 8),
              Expanded(
                child: Text('upcoming_appointments'.tr(),
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: kBlue)),
              ),
              // زرار تفاعلي ذكي وأنيق يفتح قائمة إضافة موعد جديد
              GestureDetector(
                onTap: () {
                  if (uid.isNotEmpty) {
                    _showAddAppointmentBottomSheet(context, uid);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kTeal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.add, size: 14, color: kTeal),
                      const SizedBox(width: 4),
                      Text(
                        'add'.tr().isNotEmpty ? 'add'.tr() : '+ Add',
                        style: const TextStyle(color: kTeal, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _appointmentsList(),
        ],
      ),
    );
  }

  void _showAddAppointmentBottomSheet(BuildContext context, String doctorId) {
    final patientNameController = TextEditingController();
    final patientIdController = TextEditingController();
    final timeController = TextEditingController();
    final typeController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: kBg,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            top: 16,
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Add New Appointment',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kBlue),
              ),
              const SizedBox(height: 16),
              // حقل اسم المريض
              TextField(
                controller: patientNameController,
                decoration: InputDecoration(
                  labelText: 'Patient Name',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              // حقل معرف المريض ID
              TextField(
                controller: patientIdController,
                decoration: InputDecoration(
                  labelText: 'Patient UID / ID',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              // حقل وقت وتاريخ الموعد
              TextField(
                controller: timeController,
                decoration: InputDecoration(
                  labelText: 'Time & Date (e.g., 10:30 PM, 14 Dec)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              // حقل نوع الكشف (استشارة، كشف جديد)
              TextField(
                controller: typeController,
                decoration: InputDecoration(
                  labelText: 'Appointment Type (e.g., Consultation)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              // زر حفظ الموعد في الفايربيز
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final pName = patientNameController.text.trim();
                    final pId = patientIdController.text.trim();
                    final apptTime = timeController.text.trim();
                    final apptType = typeController.text.trim();

                    if (pName.isEmpty || apptTime.isEmpty) return;

                    Navigator.pop(context); // إغلاق القائمة السفلية

                    // حفظ بيانات الموعد الجديد مباشرة في كولكشن المواعيد العام للتطبيق
                    await FirebaseFirestore.instance
                        .collection('appointments')
                        .add({
                      'doctorId': doctorId,
                      'patientId': pId,
                      'patientName': pName,
                      'time': apptTime,
                      'type': apptType,
                      'status': 'Confirmed', // الموعد مؤكد تلقائياً طالما أضافه الدكتور بنفسه
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kTeal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save Appointment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }


  Widget _appointmentsList() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text('please_login'.tr()),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('doctorId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator(color: kTeal)),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text('no_appointments'.tr()),
          );
        }

        // الترتيب اليدوي السريع من الأحدث للأقدم
        var sortedDocs = List.from(docs);
        sortedDocs.sort((a, b) {
          final dataA = a.data() as Map<String, dynamic>;
          final dataB = b.data() as Map<String, dynamic>;
          final t1 = dataA['createdAt'] as Timestamp?;
          final t2 = dataB['createdAt'] as Timestamp?;
          if (t1 == null) return 1;
          if (t2 == null) return -1;
          return t2.compareTo(t1);
        });

        // 🛠️ تحديد ارتفاع ثابت ومحكوم عشان المواعيد تعمل سكرول جوة الكارت نفسه ↕️
        return SizedBox(
          height: 180,
          child: ListView.builder(
            shrinkWrap: true,
            physics: const BouncingScrollPhysics(), // سكرول داخلي ناعم ومطاطي
            itemCount: sortedDocs.length,
            itemBuilder: (context, index) {
              final data = sortedDocs[index].data() as Map<String, dynamic>;
              return _appointmentRow(data);
            },
          ),
        );
      },
    );
  }



  Widget _appointmentRow(Map<String, dynamic> a) {
    final status = (a['status'] ?? 'Confirmed').toString();
    final patientId = (a['patientId'] ?? a['id'] ?? '').toString();
    final time = (a['time'] ?? '').toString();
    final type = (a['type'] ?? 'Consultation').toString();
    final savedName = (a['patientName'] ?? a['name'] ?? 'Patient').toString();

    Color statusColor = Colors.green;
    if (status == 'Cancelled') {
      statusColor = Colors.redAccent;
    } else if (status == 'Pending') {
      statusColor = Colors.orange;
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('patients').doc(patientId).snapshots(),
      builder: (context, patientSnap) {
        final patientData = patientSnap.data?.data() ?? {};
        final patientName = (patientData['fullName'] ?? patientData['name'] ?? savedName).toString();
        final imgUrl = (patientData['profileImageUrl'] ?? patientData['imageUrl'] ?? '').toString();

        // استخدام دالة البارسينج المعتمدة عندك لقراءة صورة المريض بالشكل الصحيح
        final ImageProvider patientPhoto = _parseAvatar(imgUrl);

        final tagId = patientId.isNotEmpty && patientId.length > 5
            ? '#P-${patientId.substring(0, 5).toUpperCase()}'
            : '#P-NEW';

        return Container(
          margin: const EdgeInsets.only(bottom: 10, left: 2, right: 2),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF4FAFA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kTeal.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.grey[200],
                backgroundImage: patientPhoto, // عرض الصورة المصلحة للمريض
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      patientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: kBlue, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          tagId,
                          style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 6),
                        Container(width: 3, height: 3, decoration: const BoxDecoration(color: Colors.grey, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            time,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kTeal),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    type,
                    style: const TextStyle(fontSize: 11, color: kBlue, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.tr().isNotEmpty ? status.tr() : status,
                      style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
            ],
          ),
        );
      },
    );
  }





  Widget _quickActionsCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD4F1F1))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt, color: kTeal),
              const SizedBox(width: 6),
              Text('quick_actions'.tr(),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold, color: kBlue)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _action(Icons.description, 'dash_posts'.tr(), Colors.lightBlue,(){
                Navigator.pushNamed(context, '/Posts');
              }),
              _action(Icons.local_hospital,'dash_emergency'.tr() , Colors.red,(){
                Navigator.pushNamed(context, '/DoctorEmergency');
              }),
              _action(Icons.chat_bubble_outline,'dash_chat'.tr() , Colors.deepPurple,(){
                Navigator.pushNamed(context, '/messages');
              }),
              _action(Icons.auto_awesome,'dash_ai'.tr() , Colors.green,(){
                Navigator.pushNamed(context, '/AI');
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String title, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 90,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14)),
          child: Column(
            mainAxisAlignment: Color(0xFF0A5BA5) == color ? MainAxisAlignment.center : MainAxisAlignment.center,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 6),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
