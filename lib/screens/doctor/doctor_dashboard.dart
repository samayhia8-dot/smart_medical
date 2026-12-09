import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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
          child: Column(
            children: [
              _header(),
              const SizedBox(height: 12),
              _welcomeCard(),
              const SizedBox(height: 12),
              if (uid.isNotEmpty) _statsRow(uid),
              const SizedBox(height: 14),
              _appointmentsCard(),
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
                    Text('good_morning'.tr(),
                        style: const TextStyle(color: Colors.white, fontSize: 14)),
                    const SizedBox(height: 4),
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

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('patients')
              .where('doctorId', isEqualTo: uid)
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
                        '$totalPatients registered'),
                    const SizedBox(width: 8),
                    _statCard(
                        Icons.event_available,
                        "todays_appointments".tr(),
                        '$totalAppts',
                        '$upcomingCount upcoming'),
                    const SizedBox(width: 8),
                    _statCard(
                        Icons.star,
                        'average_rating'.tr(),
                        rating,
                        '$reviewsCount reviews'),
                  ],
                );
              },
            );
          },
        );
      },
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
              Text('view_all'.tr(), style: const TextStyle(color: kTeal, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10), 
          _appointmentsList(),
        ],
      ),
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
            child: CircularProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text('something_went_wrong'.tr()),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text('no_appointments'.tr()),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            return _appointmentRow(data);
          },
        );
      },
    );
  }

  Widget _appointmentRow(Map<String, dynamic> a) {
    final status = (a['status'] ?? '').toString();
    final statusColor = status == 'Confirmed' ? Colors.green : Colors.orange;
    final name = (a['patientName'] ?? a['name'] ?? '').toString();
    final patientId = (a['patientId'] ?? a['id'] ?? '').toString();
    final time = (a['time'] ?? '').toString();
    final type = (a['type'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: const Color(0xFFF4FAFA),
          borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundImage: AssetImage('assets/images/Patient.png'),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name.trApi(
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, color: kBlue)),
                Text('${'patient_id_prefix'.tr()}: $patientId',
                    style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
          Text(time,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: kBlue)),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: type.trApi(
                style: const TextStyle(fontSize: 10, color: kBlue)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20)),
            child: status.trApi(
                style: TextStyle(fontSize: 11, color: statusColor)),
          ),
          const Icon(Icons.chevron_right, size: 18, color: kTeal),
        ],
      ),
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
