import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:smart_medication_system/screens/chatai_screen.dart';

import 'patient_translator.dart';
import '../chat_screen.dart';

const kTeal = Color(0xFF009C9C);
const kDark = Color(0xFF0D4A57);
const kBg = Color(0xFFF0FBFB);

class PatientDashboard extends StatelessWidget {
  const PatientDashboard({super.key});

  ImageProvider _parseAvatar(String imageUrl, {bool isDoctor = false}) {
    if (imageUrl.startsWith('data:image')) {
      final cleanBase64 = imageUrl.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '');
      return MemoryImage(base64Decode(cleanBase64));
    } else if (imageUrl.startsWith('http')) {
      return NetworkImage(imageUrl);
    }
    return AssetImage(isDoctor ? 'assets/images/female_doctor.png' : 'assets/images/Patient.png');
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        backgroundColor: kBg,
        body: Center(child: Text('please_login'.tr())),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('patients')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        final patientData = snapshot.data?.data() ?? {};
        final patientName = (patientData['fullName'] ?? 'Patient').toString();
        final profileImageUrl = (patientData['profileImageUrl'] ?? patientData['imageUrl'] ?? '').toString();
        final doctorId = (patientData['doctorId'] ?? '').toString();
        final patientIdTag = '#P-${uid.substring(0, uid.length > 5 ? 5 : uid.length).toUpperCase()}';

        final ImageProvider patientPhoto = _parseAvatar(profileImageUrl, isDoctor: false);

        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(patientPhoto),
                  const SizedBox(height: 16),
                  _welcomeCard(patientName, patientIdTag, patientPhoto),
                  const SizedBox(height: 16),
                  // _statsRow(uid),
                  _statsRow(context),
                  const SizedBox(height: 20),
                  _sectionTitle(),
                  const SizedBox(height: 12),
                  _medsList(uid),
                  const SizedBox(height: 8),
                  _doctorCard(context, doctorId, uid),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.bolt, color: Colors.orange),
                      const SizedBox(width: 6),
                      Text(
                        'quick_actions'.tr(),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: kDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _quickActions(context, doctorId, uid),
                ],
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => Chatai()),
              );
            },
            backgroundColor: kTeal,
            shape: const CircleBorder(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.smart_toy_outlined, color: Colors.white),
                Text('ai_assistant'.tr(), style: const TextStyle(color: Colors.white, fontSize: 10)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(ImageProvider patientPhoto) {
    return Row(
      children: [
        Image.asset(
            'assets/images/7c2f57a9-2c62-48d5-8175-fdd5e2cbd353(1).png',
            height: 50),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Healix',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: kTeal)),
              Text('app_tagline'.tr(),
                  style: const TextStyle(fontSize: 12, color: kTeal)),
            ],
          ),
        ),
        Stack(
          children: [
            const Icon(Icons.notifications_none, size: 30, color: kTeal),
            Positioned(
              right: 4,
              top: 2,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                    color: Colors.redAccent, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
        const SizedBox(width: 10),
        CircleAvatar(
          radius: 20,
          backgroundImage: patientPhoto,
        ),
      ],
    );
  }

  Widget _welcomeCard(String name, String patientId, ImageProvider photo) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kTeal, Color(0xFF3DBFC4)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.white,
            child: CircleAvatar(
              radius: 37,
              backgroundImage: photo,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('good_day'.tr(),
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
                name.trApi(
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('welcome_quote'.tr(),
                    style: const TextStyle(color: Colors.white, fontSize: 11)),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20)),
                  child: Text('${'patient_id'.tr()}: $patientId',
                      style: const TextStyle(
                          color: kTeal,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsRow(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('patients')
          .doc(uid)
          .collection('medications')
          .snapshots(),
      builder: (context, snapshot) {
        int count = 0;
        if (snapshot.hasData) {
          count = snapshot.data!.docs.length;
        }

        return Row(
          children: [
            _statCard(
              Icons.medication,
              'Total\nMedications',
              '$count',
              'Tap to add',
              Colors.teal,
              () {
                _showAddDialog(context);
              },
            ),
            const SizedBox(width: 8),
            _statCard(
              Icons.calendar_month,
              "Today's\nDoses",
              '$count',
              'Scheduled',
              Colors.lightBlue,
              null,
            ),
            const SizedBox(width: 8),
            _statCard(
              Icons.check_circle,
              'Completed\nDoses',
              '0',
              'None yet',
             Colors.green,
             null,
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(IconData icon, String title, String number, String sub,
      Color color, VoidCallback? onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 6),
              Text(title,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(number,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold, color: kDark)),
              Text(sub, style: const TextStyle(fontSize: 11, color: kTeal)),
            ],
          ),
        ),
      ),
    );
  }
  void _showAddDialog(BuildContext context) {
    final nameController = TextEditingController();
    final dosageController = TextEditingController();
    final frequencyController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Medication'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: dosageController,
                decoration: const InputDecoration(labelText: 'Dosage'),
              ),
              TextField(
                controller: frequencyController,
                decoration: const InputDecoration(labelText: 'Frequency'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  return;
                }

                final uid = FirebaseAuth.instance.currentUser!.uid;
                
                try {
                  await FirebaseFirestore.instance
                      .collection('patients')
                      .doc(uid)
                      .collection('medications')
                      .add({
                    'name': nameController.text.trim(),
                    'dosage': dosageController.text.trim(),
                    'frequency': frequencyController.text.trim(),
                    'status': 'Upcoming',
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  Navigator.pop(dialogContext);
                } catch (e) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not add: $e')),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  Widget _sectionTitle() {
    return Row(
      children: [
        const Icon(Icons.calendar_month, color: kTeal),
        const SizedBox(width: 8),
        Expanded(
          child: Text('todays_schedule'.tr(),
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, color: kDark)),
        ),
        Text('view_all'.tr(), style: const TextStyle(color: kTeal)),
      ],
    );
  }

  Widget _medsList(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('patients')
          .doc(uid)
          .collection('medications')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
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
            child: Text('no_medications'.tr()),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            return _medCard(data);
          },
        );
      },
    );
  }

  Widget _medCard(Map<String, dynamic> m) {
    final status = m['status']?.toString() ?? 'Upcoming';
    final name = m['name']?.toString() ?? '';
    final details = m['details']?.toString() ?? '';

    Color statusColor = Colors.blue;
    IconData statusIcon = Icons.access_time;
    if (status == 'Taken') {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
    } else if (status == 'Missed') {
      statusColor = Colors.red;
      statusIcon = Icons.cancel;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: statusColor.withOpacity(0.15),
            child: Icon(Icons.medication, color: statusColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name.trApi(
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: kDark)),
                const SizedBox(height: 2),
                details.trApi(
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.08),
              border: Border.all(color: statusColor),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(statusIcon, size: 14, color: statusColor),
                const SizedBox(width: 4),
                status.trApi(
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }

  Widget _doctorCard(BuildContext context, String doctorId, String patientId) {
    if (doctorId.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: kTeal),
            const SizedBox(width: 10),
            Text('no_doctor_assigned'.tr(),
                style: const TextStyle(color: kDark, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('doctors')
          .doc(doctorId)
          .snapshots(),
      builder: (context, snapshot) {
        final doctorData = snapshot.data?.data() ?? {};
        final doctorName = (doctorData['fullName'] ?? 'Doctor').toString();
        final specialty = (doctorData['specialization'] ?? doctorData['specialty'] ?? 'General').toString();
        final doctorImageUrl = (doctorData['profileImageUrl'] ?? doctorData['imageUrl'] ?? '').toString();

        final ImageProvider doctorPhoto = _parseAvatar(doctorImageUrl, isDoctor: true);

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              CircleAvatar(
                radius: 38,
                backgroundImage: doctorPhoto,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('your_doctor'.tr(),
                        style: const TextStyle(color: kTeal, fontSize: 12)),
                    'Dr. $doctorName'.trApi(
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: kDark)),
                    specialty.trApi(
                        style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 4),
                    _upcomingAppointmentWidget(patientId, doctorId),
                  ],
                ),
              ),
              Column(
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/myDoctor');
                    },
                    style: OutlinedButton.styleFrom(
                        foregroundColor: kTeal,
                        side: const BorderSide(color: kTeal)),
                    child: Text('view_all'.tr(),
                        style: const TextStyle(fontSize: 11)),
                  ),
                  const SizedBox(height: 4),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            patientId: patientId,
                            doctorId: doctorId,
                            otherUserName: 'Dr. $doctorName',
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: kTeal, foregroundColor: Colors.white),
                    icon: const Icon(Icons.chat_bubble_outline, size: 16),
                    label:
                        Text('chat'.tr(), style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _upcomingAppointmentWidget(String patientId, String doctorId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: patientId)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Text('no_upcoming_appointment'.tr(),
              style: const TextStyle(fontSize: 11, color: Colors.grey));
        }

        final apptData = docs.first.data() as Map<String, dynamic>;
        final timeStr = (apptData['time'] ?? apptData['date'] ?? 'Upcoming').toString();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Text('next_appointment'.tr(),
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            timeStr.trApi(
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: kDark)),
          ],
        );
      },
    );
  }

  Widget _quickActions(BuildContext context, String doctorId, String patientId) {
    return Row(
      children: [
        _actionCard(Icons.local_hospital, 'emergency_title'.tr(), Colors.red, () {
          Navigator.pushNamed(context, '/Emergency');
        }),
        const SizedBox(width: 10),
        _actionCard(Icons.chat_bubble_outline, 'chat_with_doctor'.tr(), Colors.blue, () {
          if (doctorId.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(
                  patientId: patientId,
                  doctorId: doctorId,
                  otherUserName: 'Doctor',
                ),
              ),
            );
          } else {
            Navigator.pushNamed(context, '/messages');
          }
        }),
        const SizedBox(width: 10),
        _actionCard(Icons.description, 'medical_posts'.tr(), Colors.deepPurple, () {
          Navigator.pushNamed(context, '/PatientPosts');
        }),
      ],
    );
  }

  Widget _actionCard(IconData icon, String title, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 100,
          decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: kDark)),
            ],
          ),
        ),
      ),
    );
  }
}
