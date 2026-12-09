import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'patient_translator.dart';

class PatientSettingsScreen extends StatefulWidget {
  const PatientSettingsScreen({super.key});

  @override
  State<PatientSettingsScreen> createState() => _PatientSettingsScreenState();
}

class _PatientSettingsScreenState extends State<PatientSettingsScreen> {
  bool notifications = true;
  bool medicationReminders = true;
  bool isUploading = false;
  String? localBase64Image;

  final Color primaryColor = const Color(0xFF008F83);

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

  Future<void> _pickAndSaveLocalImage(String uid) async {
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

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('local_profile_image_$uid', base64String);

      await FirebaseFirestore.instance.collection('patients').doc(uid).update({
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
        SnackBar(content: Text('Error saving photo: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  void _showEditProfileDialog(Map<String, dynamic> data, String uid) {
    final nameController = TextEditingController(text: (data['fullName'] ?? '').toString());
    final phoneController = TextEditingController(text: (data['phoneNumber'] ?? data['phone'] ?? '').toString());
    final addressController = TextEditingController(text: (data['address'] ?? '').toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("profile_settings".tr()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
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
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
              onPressed: () async {
                final updates = <String, dynamic>{
                  'fullName': nameController.text.trim(),
                  'phoneNumber': phoneController.text.trim(),
                  'phone': phoneController.text.trim(),
                  'address': addressController.text.trim(),
                };

                await FirebaseFirestore.instance.collection('patients').doc(uid).update(updates);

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

  void showOption(String title, String message) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('logout'.tr()),
          content: const Text(
            'Are you sure you want to logout?',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.of(context, rootNavigator: true).pop();
                PatientTranslator.lang.value = 'en';
                Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
                  '/roleSelection',
                  (route) => false,
                );
                await FirebaseAuth.instance.signOut();
              },
              child: Text(
                'logout'.tr(),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget settingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFE5F2EE),
        child: Icon(icon, color: primaryColor),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: Colors.black54,
      ),
      onTap: onTap,
    );
  }

  Widget switchItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFE5F2EE),
        child: Icon(icon, color: primaryColor),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11),
      ),
      trailing: Switch(
        value: value,
        activeTrackColor: primaryColor,
        onChanged: onChanged,
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 12,
        top: 15,
        bottom: 5,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F7),
      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'settings'.tr(),
              style: const TextStyle(fontSize: 19),
            ),
            Text(
              'app_tagline'.tr(),
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 18),
            child: Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: uid == null
          ? Center(child: Text('please_login'.tr()))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('patients').doc(uid).snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? {};
                final name = (data['fullName'] ?? 'Patient').toString();
                final email = (data['email'] ?? FirebaseAuth.instance.currentUser?.email ?? '').toString();
                final imageUrl = (data['profileImageUrl'] ?? data['imageUrl'] ?? '').toString();

                ImageProvider photo;
                if (localBase64Image != null && localBase64Image!.isNotEmpty) {
                  photo = MemoryImage(base64Decode(localBase64Image!));
                } else if (imageUrl.isNotEmpty && imageUrl.startsWith('data:image')) {
                  final cleanBase64 = imageUrl.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '');
                  photo = MemoryImage(base64Decode(cleanBase64));
                } else if (imageUrl.isNotEmpty && imageUrl.startsWith('http')) {
                  photo = NetworkImage(imageUrl);
                } else {
                  photo = const AssetImage('assets/images/Patient.png');
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => _pickAndSaveLocalImage(uid),
                              child: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 27,
                                    backgroundColor: const Color(0xFFE5F2EE),
                                    backgroundImage: photo,
                                  ),
                                  if (isUploading)
                                    Positioned.fill(
                                      child: CircularProgressIndicator(color: primaryColor),
                                    )
                                  else
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: CircleAvatar(
                                        radius: 10,
                                        backgroundColor: primaryColor,
                                        child: const Icon(
                                          Icons.camera_alt,
                                          size: 10,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  name.trApi(
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    email.isNotEmpty ? email : 'profile_settings_sub'.tr(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, size: 18, color: Colors.grey),
                              onPressed: () => _showEditProfileDialog(data, uid),
                            ),
                          ],
                        ),
                      ),
                      sectionTitle('account'.tr()),
                      settingItem(
                        icon: Icons.person_outline,
                        title: 'profile_settings'.tr(),
                        subtitle: 'profile_settings_sub'.tr(),
                        onTap: () => _showEditProfileDialog(data, uid),
                      ),
                      settingItem(
                        icon: Icons.lock_outline,
                        title: 'account_security'.tr(),
                        subtitle: 'account_security_sub'.tr(),
                        onTap: () {
                          showOption(
                            'account_security'.tr(),
                            'Logged in: $email',
                          );
                        },
                      ),
                      sectionTitle('app_preferences'.tr()),
                      switchItem(
                        icon: Icons.notifications_none,
                        title: 'notifications'.tr(),
                        subtitle: 'notifications_sub'.tr(),
                        value: notifications,
                        onChanged: (value) {
                          setState(() {
                            notifications = value;
                          });
                        },
                      ),
                      switchItem(
                        icon: Icons.medication_outlined,
                        title: 'medication_reminders'.tr(),
                        subtitle: 'medication_reminders_sub'.tr(),
                        value: medicationReminders,
                        onChanged: (value) {
                          setState(() {
                            medicationReminders = value;
                          });
                        },
                      ),
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE5F2EE),
                          child: Icon(Icons.language, color: primaryColor),
                        ),
                        title: Text(
                          'language'.tr(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'language_sub'.tr(),
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: DropdownButton<String>(
                          value: PatientTranslator.lang.value,
                          underline: const SizedBox(),
                          icon: const Icon(Icons.keyboard_arrow_down),
                          items: const [
                            DropdownMenuItem(
                              value: 'en',
                              child: Text('English 🇺🇸', style: TextStyle(fontSize: 13)),
                            ),
                            DropdownMenuItem(
                              value: 'ar',
                              child: Text('العربية 🇪🇬', style: TextStyle(fontSize: 13)),
                            ),
                          ],
                          onChanged: (code) async {
                            if (code != null) {
                              setState(() {
                                PatientTranslator.lang.value = code;
                              });
                              final uid = FirebaseAuth.instance.currentUser?.uid;
                              if (uid != null) {
                                final prefs = await SharedPreferences.getInstance();
                                await prefs.setString('patient_lang_$uid', code);
                              }
                            }
                          },
                        ),
                      ),
                      sectionTitle('support_legal'.tr()),
                      settingItem(
                        icon: Icons.shield_outlined,
                        title: 'privacy_data'.tr(),
                        subtitle: 'privacy_data_sub'.tr(),
                        onTap: () {
                          showOption(
                            'privacy_data'.tr(),
                            'All your health data is encrypted and secure.',
                          );
                        },
                      ),
                      settingItem(
                        icon: Icons.help_outline,
                        title: 'help_support'.tr(),
                        subtitle: 'help_support_sub'.tr(),
                        onTap: () {
                          showOption(
                            'help_support'.tr(),
                            'Contact support team at support@healix.com',
                          );
                        },
                      ),
                      const SizedBox(height: 15),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEEEE),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.logout,
                            color: Colors.red,
                          ),
                          title: Text(
                            'logout'.tr(),
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.red,
                            size: 16,
                          ),
                          onTap: showLogoutDialog,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
