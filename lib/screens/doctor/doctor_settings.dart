import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_medication_system/screens/doctor/doctor_translator.dart';

const kTeal = Color(0xFF009C9C);
const kBlue = Color(0xFF0A5BA5);
const kBg = Color(0xFFF2FCFC);

class DoctorSettingsScreen extends StatefulWidget {
  const DoctorSettingsScreen({super.key});

  @override
  State<DoctorSettingsScreen> createState() => _DoctorSettingsScreenState();
}

class _DoctorSettingsScreenState extends State<DoctorSettingsScreen> {
  bool apptReminders = true;
  bool patientMessages = true;
  bool medicationAlerts = true;
  bool isDarkMode = false;
  bool isUploading = false;
  String? localBase64Image;

  @override
  void initState() {
    super.initState();
    _loadLocalProfileImage();
  }

  Future<void> _loadLocalProfileImage() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    final savedBase64 = prefs.getString('local_profile_image_$uid');
    if (savedBase64 != null && savedBase64.isNotEmpty && mounted) {
      setState(() {
        localBase64Image = savedBase64;
      });
    }
  }

  Future<void> _pickAndSaveLocalImage(String uid, bool isDoctor) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 500,
        maxHeight: 500,
      );

      if (pickedFile == null) return;

      setState(() {
        isUploading = true;
      });

      final bytes = await pickedFile.readAsBytes();
      final base64String = base64Encode(bytes);
      final dataUrl = 'data:image/jpeg;base64,$base64String';

      // 1. Save locally in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('local_profile_image_$uid', base64String);

      // 2. Update Firestore so image appears across ALL other screens in real time
      final collection = isDoctor ? 'doctors' : 'patients';
      await FirebaseFirestore.instance.collection(collection).doc(uid).update({
        'profileImageUrl': dataUrl,
        'imageUrl': dataUrl,
      });

      if (!mounted) return;
      setState(() {
        localBase64Image = base64String;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('changes_saved'.tr())),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving image: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  void _showEditProfileDialog(Map<String, dynamic> data, bool isDoctor, String uid) {
    final nameController = TextEditingController(text: (data['fullName'] ?? '').toString());
    final specController = TextEditingController(text: (data['specialization'] ?? '').toString());
    final phoneController = TextEditingController(text: (data['phoneNumber'] ?? data['phone'] ?? '').toString());
    final addressController = TextEditingController(text: (data['clinicAddress'] ?? data['address'] ?? '').toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("edit_profile".tr()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                if (isDoctor)
                  TextField(
                    controller: specController,
                    decoration: const InputDecoration(labelText: 'Specialization'),
                  ),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                TextField(
                  controller: addressController,
                  decoration: InputDecoration(labelText: isDoctor ? 'Clinic Location' : 'Address'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: kTeal),
              onPressed: () async {
                final collection = isDoctor ? 'doctors' : 'patients';
                final updates = <String, dynamic>{
                  'fullName': nameController.text.trim(),
                  'phoneNumber': phoneController.text.trim(),
                  'phone': phoneController.text.trim(),
                };
                if (isDoctor) {
                  updates['specialization'] = specController.text.trim();
                  updates['clinicAddress'] = addressController.text.trim();
                } else {
                  updates['address'] = addressController.text.trim();
                }

                await FirebaseFirestore.instance.collection(collection).doc(uid).update(updates);

                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("changes_saved".tr())),
                );
              },
              child: Text("save_changes".tr(), style: const TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        backgroundColor: kBg,
        body: const Center(child: Text('Please login to view settings')),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('doctors').doc(uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: kBg,
            body: Center(child: CircularProgressIndicator(color: kTeal)),
          );
        }

        final doctorData = snapshot.data?.data() ?? {};
        final isDoctor = snapshot.hasData && snapshot.data!.exists;

        // If not doctor, check patients collection
        if (!isDoctor) {
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('patients').doc(uid).snapshots(),
            builder: (context, patientSnapshot) {
              if (patientSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: kBg,
                  body: Center(child: CircularProgressIndicator(color: kTeal)),
                );
              }
              final pData = patientSnapshot.data?.data() ?? {};
              return _buildSettingsContent(pData, isDoctor: false, uid: uid);
            },
          );
        }

        return _buildSettingsContent(doctorData, isDoctor: true, uid: uid);
      },
    );
  }

  Widget _buildSettingsContent(Map<String, dynamic> data, {required bool isDoctor, required String uid}) {
    final rawName = (data['fullName'] ?? 'User').toString();
    final name = isDoctor ? 'Dr. $rawName' : rawName;
    final specialty = isDoctor ? (data['specialization'] ?? 'Specialist').toString() : 'Patient Account';
    final email = (data['email'] ?? FirebaseAuth.instance.currentUser?.email ?? '').toString();
    final phone = (data['phoneNumber'] ?? data['phone'] ?? '').toString();
    final imageUrl = (data['profileImageUrl'] ?? data['imageUrl'] ?? '').toString();

    ImageProvider avatarPhoto;
    if (localBase64Image != null && localBase64Image!.isNotEmpty) {
      avatarPhoto = MemoryImage(base64Decode(localBase64Image!));
    } else if (imageUrl.isNotEmpty && imageUrl.startsWith('data:image')) {
      final cleanBase64 = imageUrl.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '');
      avatarPhoto = MemoryImage(base64Decode(cleanBase64));
    } else if (imageUrl.isNotEmpty && imageUrl.startsWith('http')) {
      avatarPhoto = NetworkImage(imageUrl);
    } else {
      avatarPhoto = AssetImage(isDoctor ? 'assets/images/male_doctor.png' : 'assets/images/Patient.png');
    }

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _header(avatarPhoto),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                children: [
                  _profileCard(name, specialty, email, phone, avatarPhoto, data, isDoctor, uid),
                  const SizedBox(height: 14),
                  _securityCard(),
                  const SizedBox(height: 14),
                  _notificationsCard(),
                  const SizedBox(height: 14),
                  _appearanceCard(),
                  const SizedBox(height: 14),
                  _logoutBtn(),
                ],
              ),
            ),
            _saveButton(),
          ],
        ),
      ),
    );
  }

  Widget _header(ImageProvider avatarPhoto) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        children: [
          Image.asset(
            'assets/images/7c2f57a9-2c62-48d5-8175-fdd5e2cbd353(1).png',
            height: 50,
            errorBuilder: (c, o, s) =>
                const Icon(Icons.medical_services, color: kTeal, size: 40),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Healix',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kTeal,
                  ),
                ),
                Text(
                  'Your Health .. Our Priority',
                  style: TextStyle(fontSize: 11, color: kTeal),
                ),
              ],
            ),
          ),
          const Icon(Icons.notifications_none, size: 28, color: kBlue),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 20,
            backgroundImage: avatarPhoto,
          ),
        ],
      ),
    );
  }

  Widget _profileCard(
      String name,
      String specialty,
      String email,
      String phone,
      ImageProvider photo,
      Map<String, dynamic> data,
      bool isDoctor,
      String uid) {
    return _sectionCard(
      icon: Icons.person_outline,
      title: "profile_info_title".tr(),
      subtitle: "profile_info_sub".tr(),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _pickAndSaveLocalImage(uid, isDoctor),
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundImage: photo,
                      backgroundColor: Colors.transparent,
                    ),
                    if (isUploading)
                      const Positioned.fill(
                        child: CircularProgressIndicator(color: kTeal),
                      )
                    else
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: kTeal,
                          child: const Icon(
                            Icons.camera_alt,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    name.trApi(
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: kBlue,
                        fontSize: 16,
                      ),
                    ),
                    specialty.trApi(
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    if (email.isNotEmpty)
                      Text(
                        email,
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: ElevatedButton.icon(
              onPressed: () => _showEditProfileDialog(data, isDoctor, uid),
              icon: const Icon(Icons.edit, size: 16, color: Colors.white),
              label: Text(
                "edit_profile".tr(),
                style: const TextStyle(fontSize: 13, color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: kTeal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _securityCard() {
    return _sectionCard(
      icon: Icons.lock_outline,
      title: "security_title".tr(),
      subtitle: "security_sub".tr(),
      child: Column(
        children: [
          _arrowRow(
            Icons.lock_reset,
            "change_password".tr(),
            "change_password_sub".tr(),
          ),
          const Divider(height: 20, color: Color(0xFFEAF5F4)),
          _arrowRow(
            Icons.devices,
            "active_sessions".tr(),
            "active_sessions_sub".tr(),
          ),
        ],
      ),
    );
  }

  Widget _notificationsCard() {
    return _sectionCard(
      icon: Icons.notifications_none,
      title: "notifications_title".tr(),
      subtitle: "notifications_sub".tr(),
      child: Column(
        children: [
          _switchRow(
            Icons.calendar_month_outlined,
            "appt_reminders".tr(),
            "appt_reminders_sub".tr(),
            apptReminders,
            (v) {
              setState(() => apptReminders = v);
            },
          ),
          _switchRow(
            Icons.chat_bubble_outline,
            "patient_messages".tr(),
            "patient_messages_sub".tr(),
            patientMessages,
            (v) {
              setState(() => patientMessages = v);
            },
          ),
          _switchRow(
            Icons.medication_outlined,
            "medication_alerts".tr(),
            "medication_alerts_sub".tr(),
            medicationAlerts,
            (v) {
              setState(() => medicationAlerts = v);
            },
          ),
        ],
      ),
    );
  }

  Widget _appearanceCard() {
    return _sectionCard(
      icon: Icons.palette_outlined,
      title: "appearance_title".tr(),
      subtitle: "appearance_sub".tr(),
      child: Column(
        children: [
          _switchRow(
            Icons.dark_mode_outlined,
            "dark_mode".tr(),
            "dark_mode_sub".tr(),
            isDarkMode,
            (v) {
              setState(() {
                isDarkMode = v;
              });
            },
          ),
          const Divider(height: 20, color: Color(0xFFEAF5F4)),
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFFE0F7F7),
                child: Icon(Icons.language, color: kTeal, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "language".tr(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: kBlue,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      "language_sub".tr(),
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButton<String>(
                  value: DoctorTranslator.lang.value,
                  underline: const SizedBox(),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.grey,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'en',
                      child: Text(
                        'English 🇺🇸',
                        style: TextStyle(fontSize: 13, color: kBlue),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'ar',
                      child: Text(
                        'العربية 🇪🇬',
                        style: TextStyle(fontSize: 13, color: kBlue),
                      ),
                    ),
                  ],
                  onChanged: (langCode) async {
                    if (langCode != null) {
                      setState(() {
                        DoctorTranslator.lang.value = langCode;
                      });
                      final uid = FirebaseAuth.instance.currentUser?.uid;
                      if (uid != null) {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('doctor_lang_$uid', langCode);
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _logoutBtn() {
    return InkWell(
      onTap: () async {
        DoctorTranslator.lang.value = 'en';
        Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
          '/roleSelection',
          (route) => false,
        );
        await FirebaseAuth.instance.signOut();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            const Icon(Icons.logout, color: kTeal),
            const SizedBox(width: 14),
            Text("logout".tr(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kBlue)),
          ],
        ),
      ),
    );
  }

  Widget _saveButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton.icon(
          onPressed: () {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text("changes_saved".tr())));
          },
          icon: const Icon(Icons.save_outlined, color: Colors.white),
          label: Text(
            "save_changes".tr(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: kTeal,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD4F1F1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: kTeal, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: kBlue,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: Color(0xFFEAF5F4), height: 1),
          ),
          child,
        ],
      ),
    );
  }

  Widget _arrowRow(IconData icon, String title, String sub) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFFE0F7F7),
          child: Icon(icon, color: kTeal, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: kBlue,
                  fontSize: 14,
                ),
              ),
              Text(
                sub,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
      ],
    );
  }

  Widget _switchRow(
    IconData icon,
    String title,
    String sub,
    bool val,
    ValueChanged<bool> onChange,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFE0F7F7),
            child: Icon(icon, color: kTeal, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: kBlue,
                    fontSize: 14,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
          Switch(
            value: val,
            onChanged: onChange,
            activeColor: Colors.white,
            activeTrackColor: kTeal,
            inactiveTrackColor: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }
}
