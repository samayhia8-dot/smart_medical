import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:smart_medication_system/screens/chatai_screen.dart';

import 'patient_translator.dart';
import '../chat_screen.dart';
import '../../widgets/notification_icon_button.dart';
import '../../services/notification_service.dart';

const kTeal = Color(0xFF009C9C);
const kDark = Color(0xFF0D4A57);
const kBg = Color(0xFFF0FBFB);

class PatientDashboard extends StatelessWidget {
  const PatientDashboard({super.key});

  ImageProvider _parseAvatar(String imageUrl, {bool isDoctor = false}) {
    if (imageUrl.startsWith('data:image')) {
      final cleanBase64 = imageUrl.replaceFirst(
        RegExp(r'data:image/[^;]+;base64,'),
        '',
      );
      return MemoryImage(base64Decode(cleanBase64));
    } else if (imageUrl.startsWith('http')) {
      return NetworkImage(imageUrl);
    }
    return AssetImage(
      isDoctor
          ? 'assets/images/female_doctor.png'
          : 'assets/images/Patient.png',
    );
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
        final profileImageUrl =
            (patientData['profileImageUrl'] ?? patientData['imageUrl'] ?? '')
                .toString();
        final doctorId = (patientData['doctorId'] ?? '').toString();
        final patientIdTag =
            '#P-${uid.substring(0, uid.length > 5 ? 5 : uid.length).toUpperCase()}';

        final ImageProvider patientPhoto = _parseAvatar(
          profileImageUrl,
          isDoctor: false,
        );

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
                  _buildMedicationsCard(context, uid),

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
                          color: kDark,
                        ),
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
                Text(
                  'ai_assistant'.tr(),
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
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
          height: 50,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Healix',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kTeal,
                ),
              ),
              Text(
                'app_tagline'.tr(),
                style: const TextStyle(fontSize: 12, color: kTeal),
              ),
            ],
          ),
        ),
        const NotificationIconButton(iconColor: kTeal, size: 28),
        const SizedBox(width: 10),
        CircleAvatar(radius: 20, backgroundImage: patientPhoto),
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
            child: CircleAvatar(radius: 37, backgroundImage: photo),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'good_day'.tr(),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                name.trApi(
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'welcome_quote'.tr(),
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${'patient_id'.tr()}: $patientId',
                    style: const TextStyle(
                      color: kTeal,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
              'total_medications'.tr(),
              '$count',
              'tap_to_add'.tr(),
              Colors.teal,
              () {
                _showAddDialog(context);
              },
            ),
            const SizedBox(width: 8),
            _statCard(
              Icons.calendar_month,
              'todays_doses'.tr(),
              '$count',
              'scheduled'.tr(),
              Colors.lightBlue,
              null,
            ),
            const SizedBox(width: 8),
            _statCard(
              Icons.check_circle,
              'completed_doses'.tr(),
              '0',
              'none_yet'.tr(),
              Colors.green,
              null,
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(
    IconData icon,
    String title,
    String number,
    String sub,
    Color color,
    VoidCallback? onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              Text(
                number,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: kDark,
                ),
              ),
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
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Could not add: $e')));
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMedicationsCard(BuildContext context, String uid) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_month, color: kTeal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'todays_schedule'.tr(),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: kDark,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  _showAddMedicationBottomSheet(context, uid);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: kTeal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.add, size: 14, color: kTeal),
                      const SizedBox(width: 4),
                      Text(
                        'add'.tr().isNotEmpty ? 'add'.tr() : '+ Add',
                        style: const TextStyle(
                          color: kTeal,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('patients')
                .doc(uid)
                .collection('medications')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(color: kTeal),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('something_went_wrong'.tr()),
                  ),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'no_medications'.tr().isNotEmpty
                          ? 'no_medications'.tr()
                          : 'No medications yet',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }
              return SizedBox(
                height: 240,
                child: ListView.builder(
                  scrollDirection: Axis.vertical,
                  physics: const BouncingScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final docId = doc.id;
                    final data = doc.data() as Map<String, dynamic>;

                    final name = data['name']?.toString() ?? '';
                    final intervalHours = int.tryParse(data['intervalHours']?.toString() ?? '24') ?? 24;
                    final timesPerDay = int.tryParse(data['timesPerDay']?.toString() ?? '1') ?? 1;
                    final int takenCount = int.tryParse(data['takenCount']?.toString() ?? '0') ?? 0;

                    final Timestamp? nextDoseTimestamp = data['nextDoseAt'] as Timestamp?;
                    String timeRemainingStr = '';
                    bool isTimeForDose = false;
                    if (nextDoseTimestamp != null) {
                      final DateTime nextDoseTime = nextDoseTimestamp.toDate();
                      final Duration difference = nextDoseTime.difference(DateTime.now());

                      if (difference.isNegative) {
                        timeRemainingStr = 'Dose time has arrived'.tr().isNotEmpty ? 'Dose time has arrived'.tr() : 'حان موعد الجرعة';
                        isTimeForDose = true;
                      } else {
                        final int hours = difference.inHours;
                        final int minutes = difference.inMinutes % 60;
                        timeRemainingStr = '${'remaining'.tr()}: $hours ${'hours'.tr()} $minutes ${'minutes'.tr()}';
                      }
                    }

                    Color statusColor = isTimeForDose ? Colors.orange : Colors.green;
                    String statusText = isTimeForDose
                        ? ('not_taken_yet'.tr().isNotEmpty ? 'not_taken_yet'.tr() : 'لم يؤخذ')
                        : ('taken_status'.tr().isNotEmpty ? 'taken_status'.tr() : 'تم الأخذ');

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FCFC),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kTeal.withOpacity(0.08)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: statusColor.withOpacity(0.12),
                            child: Icon(Icons.medication, color: statusColor, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: kDark, fontSize: 16),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${'completed'.tr().isNotEmpty ? 'completed'.tr() : 'خلص'} $takenCount ${'of'.tr().isNotEmpty ? 'of'.tr() : 'من'} $timesPerDay',
                                  style: const TextStyle(fontSize: 12, color: kDark, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  timeRemainingStr,
                                  style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                statusText,
                                style: TextStyle(fontSize: 13, color: statusColor, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: isTimeForDose
                                    ? () async {
                                  final int newTakenCount = takenCount + 1;
                                  if (newTakenCount >= timesPerDay) {
                                    await FirebaseFirestore.instance
                                        .collection('patients')
                                        .doc(uid)
                                        .collection('medications')
                                        .doc(docId)
                                        .delete();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('$name: ${'all_doses_completed'.tr().isNotEmpty ? 'all_doses_completed'.tr() : 'اكتملت جميع جرعات اليوم بالكامل! 🎉'}')),
                                    );
                                  }
                                  else {
                                    final DateTime nextDoseTime = DateTime.now().add(Duration(hours: intervalHours));

                                    await FirebaseFirestore.instance
                                        .collection('patients')
                                        .doc(uid)
                                        .collection('medications')
                                        .doc(docId)
                                        .update({
                                      'takenCount': newTakenCount,
                                      'nextDoseAt': Timestamp.fromDate(nextDoseTime),
                                    });

                                    await NotificationService().scheduleMedicationReminder(
                                      medicationId: docId,
                                      medicationName: name,
                                      scheduledDate: nextDoseTime,
                                    );
                                  }
                                }
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: Colors.grey[300],
                                  disabledForegroundColor: Colors.grey[600],
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: Text(
                                  'take'.tr().isNotEmpty ? 'take'.tr() : 'Take',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                onPressed: () async {
                                  await FirebaseFirestore.instance
                                      .collection('patients')
                                      .doc(uid)
                                      .collection('medications')
                                      .doc(docId)
                                      .delete();
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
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


  void _showAddMedicationBottomSheet(BuildContext context, String patientId) {
    final nameController = TextEditingController();
    final timesPerDayController = TextEditingController();
    final intervalHoursController = TextEditingController();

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
                'Add New Medication',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kDark),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Medication Name',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: timesPerDayController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Times per day',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: intervalHoursController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Every (Hours)',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final medName = nameController.text.trim();
                    final timesPerDay = int.tryParse(timesPerDayController.text.trim()) ?? 1;
                    final intervalHours = int.tryParse(intervalHoursController.text.trim()) ?? 24;

                    if (medName.isEmpty) return;

                    Navigator.pop(context);

                    // حساب توقيت أول جرعة قادمة (تلقائياً بعد عدد الساعات المحددة من الآن)
                    final DateTime firstDoseTime = DateTime.now().add(Duration(hours: intervalHours));

                    final medDoc = await FirebaseFirestore.instance
                        .collection('patients')
                        .doc(patientId)
                        .collection('medications')
                        .add({
                      'name': medName,
                      'timesPerDay': timesPerDay,
                      'intervalHours': intervalHours,
                      'status': 'Upcoming',
                      'nextDoseAt': Timestamp.fromDate(firstDoseTime),
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    await NotificationService().scheduleMedicationReminder(
                      medicationId: medDoc.id,
                      medicationName: medName,
                      scheduledDate: firstDoseTime,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kTeal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save Medication', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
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
                    fontWeight: FontWeight.bold,
                    color: kDark,
                  ),
                ),
                const SizedBox(height: 2),
                details.trApi(
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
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
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }


  Widget _doctorCard(BuildContext context, String ignoredOldDoctorId, String patientId,) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              _showDoctorsSelectionBottomSheet(context, patientId);
            },
            style: TextButton.styleFrom(foregroundColor: kTeal),
            icon: const Icon(Icons.add_circle_outline, size: 20),
            label: Text(
              'choose_doctor'.tr(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 4),

        // نفحص كولكشن doctor_pationet لجلب كل الدكاترة المربوطين بهذا المريض
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('doctor_pationet')
              .where('pationtID', isEqualTo: patientId)
              .snapshots(),
          builder: (context, connectionSnapshot) {
            if (connectionSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final connectionDocs = connectionSnapshot.data?.docs ?? [];

            if (connectionDocs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: kTeal),
                    const SizedBox(width: 10),
                    Text(
                      'no_doctor_assigned'.tr(),
                      style: const TextStyle(
                        color: kDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: connectionDocs.length,
              itemBuilder: (context, index) {
                final connectionDoc = connectionDocs[index];
                final connectionDocId = connectionDoc.id;
                final currentDoctorId = (connectionDoc.data()['doctirID'] ?? '')
                    .toString();

                if (currentDoctorId.isEmpty) return const SizedBox.shrink();

                return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('doctors')
                      .doc(currentDoctorId)
                      .snapshots(),
                  builder: (context, doctorSnapshot) {
                    if (!doctorSnapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4.0),
                        child: Center(child: LinearProgressIndicator()),
                      );
                    }

                    final doctorData = doctorSnapshot.data?.data() ?? {};
                    final doctorName = (doctorData['fullName'] ?? 'Doctor')
                        .toString();
                    final docSpecialty =
                        (doctorData['specialization'] ??
                                doctorData['specialty'] ??
                                'General')
                            .toString();
                    final doctorImageUrl =
                        (doctorData['profileImageUrl'] ??
                                doctorData['imageUrl'] ??
                                '')
                            .toString();

                    final ImageProvider doctorPhoto = _parseAvatar(
                      doctorImageUrl,
                      isDoctor: true,
                    );
                    return Stack(
                      children: [

                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsetsDirectional.only(top: 16, bottom: 16, start: 16, end: 40),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                    radius: 40,
                                    backgroundImage: doctorPhoto,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('your_doctor'.tr(),
                                            style: const TextStyle(color: kTeal, fontSize: 12, fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 2),
                                        'Dr. $doctorName'.trApi(
                                            style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: kDark)),
                                        const SizedBox(height: 2),
                                        docSpecialty.trApi(
                                            style: const TextStyle(color: Colors.grey, fontSize: 14)),
                                        const SizedBox(height: 4),
                                        _upcomingAppointmentWidget(patientId, currentDoctorId),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        Navigator.pushNamed(context, '/myDoctor');
                                      },
                                      style: OutlinedButton.styleFrom(
                                          foregroundColor: kTeal,
                                          side: const BorderSide(color: kTeal),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                      child: Text('view_all'.tr(),
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => ChatScreen(
                                              patientId: patientId,
                                              doctorId: currentDoctorId,
                                              otherUserName: 'Dr. $doctorName',
                                            ),
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor: kTeal,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                      icon: const Icon(Icons.chat_bubble_outline, size: 18),
                                      label: Text('chat'.tr(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        PositionedDirectional(
                          end: 8,
                          top: 8,
                          child: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'delete') {
                                _showDeleteConfirmationDialog(context, connectionDocId, doctorName);
                              }
                            },
                            itemBuilder: (BuildContext context) => [
                              PopupMenuItem<String>(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                    const SizedBox(width: 8),
                                    Text('delete'.tr(), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ],
                            icon: const Icon(Icons.more_vert, color: Colors.grey, size: 24),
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
      ],
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, String connectionDocId, String doctorName,) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.redAccent,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(
                'confirm_delete'.tr().isNotEmpty
                    ? 'confirm_delete'.tr()
                    : 'تأكيد الحذف',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: kDark,
                ),
              ),
            ],
          ),
          content: Text(
            'are_you_sure_delete_doctor'.tr().isNotEmpty
                ? 'are_you_sure_delete_doctor'.tr()
                : 'هل أنت متأكد من حذف الطبيب د. $doctorName؟ لا يمكنك التراجع عن هذا الإجراء.',
            style: const TextStyle(fontSize: 15, color: Colors.black87),
          ),
          actionsPadding: const EdgeInsets.only(
            bottom: 12,
            right: 16,
            left: 16,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.grey[600]),
              child: Text(
                'cancel'.tr().isNotEmpty ? 'cancel'.tr() : 'إلغاء',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await FirebaseFirestore.instance
                    .collection('doctor_pationet')
                    .doc(connectionDocId)
                    .delete();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'delete'.tr().isNotEmpty ? 'delete'.tr() : 'حذف',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDoctorsSelectionBottomSheet(BuildContext context, String patientId,) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: kBg,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'select_your_doctor'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: kDark,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('doctors')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      print("Firestore Error: ${snapshot.error}");
                      return Center(
                        child: Text(
                          'something_went_wrong'.tr() + ": ${snapshot.error}",
                        ),
                      );
                    }

                    final doctorsDocs = snapshot.data?.docs ?? [];

                    if (doctorsDocs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(child: Text('no_doctors_available'.tr())),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: doctorsDocs.length,
                      itemBuilder: (context, index) {
                        final docData = doctorsDocs[index].data();
                        final docId = doctorsDocs[index].id;
                        final docName = (docData['fullName'] ?? 'Doctor')
                            .toString();
                        final docSpecialty =
                            (docData['specialization'] ??
                                    docData['specialty'] ??
                                    'General')
                                .toString();
                        final docImg =
                            (docData['profileImageUrl'] ??
                                    docData['imageUrl'] ??
                                    '')
                                .toString();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundImage: _parseAvatar(
                                  docImg,
                                  isDoctor: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dr. $docName',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: kDark,
                                      ),
                                    ),
                                    Text(
                                      docSpecialty,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () async {
                                  Navigator.pop(context);
                                  await FirebaseFirestore.instance
                                      .collection('doctor_pationet')
                                      .add({
                                        'doctirID': docId,
                                        'pationtID': patientId,
                                      });
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kTeal,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text('choose'.tr()),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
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
          .where('doctorId', isEqualTo: doctorId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 14);
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Row(
            children: [
              const Icon(Icons.calendar_month, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                'no_appointments'.tr().isNotEmpty ? 'no_appointments'.tr() : 'No appointments',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          );
        }

        final apptData = docs.first.data() as Map<String, dynamic>;
        final String day = (apptData['apptDay'] ?? '').toString();
        final String time = (apptData['apptTime'] ?? '').toString();

        String displayTime = 'Upcoming';
        if (day.isNotEmpty && time.isNotEmpty) {
          displayTime = '$day : $time';
        } else {
          displayTime = (apptData['time'] ?? apptData['date'] ?? 'Upcoming').toString();
        }

        return Row(
          children: [
            const Icon(Icons.calendar_month, size: 14, color: kTeal),
            const SizedBox(width: 4),
            Text(
              displayTime,
              style: const TextStyle(color: kTeal, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        );
      },
    );
  }



  Widget _quickActions(BuildContext context, String doctorId, String patientId,) {
    return Row(
      children: [
        _actionCard(
          Icons.local_hospital,
          'emergency_title'.tr(),
          Colors.red,
          () {
            Navigator.pushNamed(context, '/Emergency');
          },
        ),
        const SizedBox(width: 10),
        _actionCard(
          Icons.chat_bubble_outline,
          'chat_with_doctor'.tr(),
          Colors.blue,
          () {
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
          },
        ),
        const SizedBox(width: 10),
        _actionCard(
          Icons.description,
          'medical_posts'.tr(),
          Colors.deepPurple,
          () {
            Navigator.pushNamed(context, '/PatientPosts');
          },
        ),
      ],
    );
  }

  Widget _actionCard(IconData icon, String title, Color color, VoidCallback onTap,) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 100,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: kDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
