import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'patient_translator.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notifications = true;
  bool medicationReminders = true;

  final Color primaryColor = const Color(0xFF008F83);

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
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                nav.pop();
                await FirebaseAuth.instance.signOut();
                if (!mounted) return;
                nav.pushNamedAndRemoveUntil(
                  '/roleSelection',
                  (route) => false,
                );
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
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

                final ImageProvider photo = imageUrl.isNotEmpty
                    ? NetworkImage(imageUrl)
                    : const AssetImage('assets/images/Patient.png');

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(context, '/patientProfile');
                        },
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 27,
                                backgroundColor: const Color(0xFFE5F2EE),
                                backgroundImage: photo,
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
                              const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                      sectionTitle('account'.tr()),
                      settingItem(
                        icon: Icons.person_outline,
                        title: 'profile_settings'.tr(),
                        subtitle: 'profile_settings_sub'.tr(),
                        onTap: () {
                          Navigator.pushNamed(context, '/patientProfile');
                        },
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
                          onChanged: (code) {
                            if (code != null) {
                              setState(() {
                                PatientTranslator.lang.value = code;
                              });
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
