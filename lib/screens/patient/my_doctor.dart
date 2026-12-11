import 'dart:convert'; // استيراد حزمة فك التشفير للـ Base64 بنجاح
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../chat_screen.dart';
import 'patient_translator.dart';

class MyDoctorScreen extends StatelessWidget {
  const MyDoctorScreen({super.key});
  static const kTeal = Color(0xFF008B8B);
  static const kDark = Color(0xFF1F4E5F);
  static const kBg = Color(0xFFF4FBFB);

  // دالة ذكية ومطابقة للداش بورد لقراءة الصور الشخصية للأطباء بنجاح (لوكل / Base64 / سحابية)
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
    final patientUid = FirebaseAuth.instance.currentUser?.uid;

    if (patientUid == null) {
      return Scaffold(
        backgroundColor: kBg,
        body: Center(child: Text('please_login'.tr())),
      );
    }

    return Scaffold(
      backgroundColor: kTeal,
      body: SafeArea(
        child: Column(
          children: [
            _appBar(context),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: kBg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('doctor_pationet')
                      .where('pationtID', isEqualTo: patientUid)
                      .snapshots(),
                  builder: (context, connectionSnap) {
                    if (connectionSnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: kTeal));
                    }

                    final connectionDocs = connectionSnap.data?.docs ?? [];

                    if (connectionDocs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'no_doctor_assigned'.tr(),
                            style: const TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24, top: 12),
                      itemCount: connectionDocs.length,
                      itemBuilder: (context, index) {
                        final data = connectionDocs[index].data();
                        final currentDoctorId = (data['doctirID'] ?? data['doctorId'] ?? data['doctorID'] ?? data['doctirId'] ?? '').toString().trim();

                        if (currentDoctorId.isEmpty) return const SizedBox.shrink();

                        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('doctors')
                              .doc(currentDoctorId)
                              .snapshots(),
                          builder: (context, doctorSnap) {
                            if (!doctorSnap.hasData || doctorSnap.data?.data() == null) {
                              return const SizedBox(height: 10);
                            }

                            final doctorData = doctorSnap.data!.data()!;
                            final name = (doctorData['fullName'] ?? doctorData['name'] ?? 'Doctor').toString();
                            final specialty = (doctorData['specialization'] ?? doctorData['specialty'] ?? 'Specialist').toString();
                            final address = (doctorData['clinicAddress'] ?? 'Clinic Address').toString();
                            final phone = (doctorData['phoneNumber'] ?? doctorData['phone'] ?? '').toString();
                            final experience = (doctorData['yearsExperience'] ?? '5+').toString();
                            final imgUrl = (doctorData['profileImageUrl'] ?? doctorData['imageUrl'] ?? doctorData['doctorImageUrl'] ?? '').toString();


                            // 🛠️ التعديل السحري: تمرير رابط الصورة للدالة التلقائية لتظهر فوراً!
                            ImageProvider doctorPhoto = _parseAvatar(imgUrl);

                            return Column(
                              children: [
                                _doctorHeader(context, patientUid, currentDoctorId, name, specialty, phone, doctorPhoto),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _title(Icons.local_hospital_outlined, 'Clinic Information'),
                                      _clinicCard(name, specialty, address, phone),
                                      const SizedBox(height: 20),
                                      _title(Icons.monitor_heart_outlined, 'Specialty & Experience'),
                                      _specialtyCard(specialty, experience),
                                      const SizedBox(height: 20),
                                      _title(Icons.calendar_month, 'Next Appointment'),
                                      _appointmentCard(patientUid, currentDoctorId),
                                      const SizedBox(height: 12),
                                      const Divider(thickness: 1, color: Color(0xFFD9ECEC)),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _appBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios,
              color: Colors.white,
              size: 18,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'your_doctor'.tr(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Your health is in good hands',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _doctorHeader(
    BuildContext context,
    String patientUid,
    String doctorId,
    String name,
    String specialty,
    String phone,
    ImageProvider photo,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFE6F7F7)],
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: Colors.white,
                child: CircleAvatar(radius: 44, backgroundImage: photo),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dr. $name',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: kDark,
                      ),
                    ),
                    Text(
                      specialty,
                      style: const TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9F2EF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Specialist',
                        style: TextStyle(color: kTeal, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    if (phone.isNotEmpty) {
                      final uri = Uri(scheme: 'tel', path: phone);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri);
                      }
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kTeal,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: kTeal),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(Icons.phone),
                  label: const Text('Call', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          patientId: patientUid,
                          doctorId: doctorId,
                          otherUserName: 'Dr. $name',
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kTeal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble),
                  label: const Text('Chat', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _title(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: kTeal),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: kDark,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardStyle() {
    return BoxDecoration(
      color: const Color(0xFFF7FCFC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFD9ECEC)),
    );
  }

  Widget _clinicCard(
    String name,
    String specialty,
    String address,
    String phone,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardStyle(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: kDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(specialty, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        address.isNotEmpty ? address : '123 Medical Street',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.phone, size: 18, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      phone.isNotEmpty ? phone : '+20 2 2345 6789',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/Clinic.png',
              width: 120,
              height: 90,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }

  Widget _specialtyCard(String specialty, String experience) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardStyle(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            specialty,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: kDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Professional medical care & consultation',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _info(Icons.school, 'Experience', '$experience years'),
              _info(Icons.edit_note, 'Education', 'Specialist Degree'),
              _info(Icons.language, 'Languages', 'Arabic • English'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String label, String value) {
    return Expanded(
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFDDF3F1),
            child: Icon(icon, size: 18, color: kTeal),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: kDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentCard(String patientUid, String doctorId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: patientUid)
          .where('doctorId', isEqualTo: doctorId)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: const Color(0xFFE9F6F5),
                borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.grey, size: 20),
                const SizedBox(width: 8),
                Text('no_appointments'.tr().isNotEmpty ? 'no_appointments'.tr() : 'لا توجد مواعيد قادمة حالياً',
                    style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          );
        }
        final apptData = docs.first.data() as Map<String, dynamic>;

        final String day = (apptData['apptDay'] ?? '').toString();
        final String time = (apptData['apptTime'] ?? '').toString();
        final String timeStr = (day.isNotEmpty && time.isNotEmpty) ? '$day : $time' : (apptData['time'] ?? 'Upcoming').toString();

        final apptType = (apptData['type'] ?? 'Consultation').toString();

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: const Color(0xFFE9F6F5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kTeal.withOpacity(0.12))),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: Color(0xFFD5EEEC),
                child: Icon(Icons.access_time_filled_rounded, color: kTeal, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      '${'appointment_time'.tr().isNotEmpty ? 'appointment_time'.tr() : 'موعد الحجز:'} $timeStr',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: kDark, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                        apptType,
                        style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Confirmed',
                  style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

}
