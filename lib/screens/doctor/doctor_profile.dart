import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'doctor_translator.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  String fullName = '';
  String email = '';
  String specialization = '';
  String clinicAddress = '';
  String phoneNumber = '';
  String imageUrl = '';

  bool isLoading = true;

  ImageProvider _parseAvatar(String imageUrl) {
    if (imageUrl.startsWith('data:image')) {
      final cleanBase64 = imageUrl.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '');
      return MemoryImage(base64Decode(cleanBase64));
    } else if (imageUrl.startsWith('http')) {
      return NetworkImage(imageUrl);
    }
    return const AssetImage('assets/images/male_doctor.png');
  }

  Future<void> loadDoctorData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
      return;
    }

    final doctorDoc = await FirebaseFirestore.instance
        .collection('doctors')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    if (doctorDoc.exists) {
      final data = doctorDoc.data()!;

      setState(() {
        fullName = (data['fullName'] ?? '').toString();
        email = (data['email'] ?? '').toString();
        specialization = (data['specialization'] ?? '').toString();
        clinicAddress = (data['clinicAddress'] ?? '').toString();
        phoneNumber = (data['phoneNumber'] ?? data['phone'] ?? '').toString();
        imageUrl = (data['profileImageUrl'] ?? data['imageUrl'] ?? '').toString();
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    loadDoctorData();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final ImageProvider avatar = _parseAvatar(imageUrl);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Center(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(bottom: 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF00A9B5), Color(0xFFB9F3F3)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          const SizedBox(width: 20),
                          Expanded(
                            child: Text(
                              'doctor_profile_title'.tr(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 40),
                        ],
                      ),
                      const SizedBox(height: 15),
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.white,
                        child: CircleAvatar(
                          radius: 46,
                          backgroundImage: avatar,
                        ),
                      ),
                      const SizedBox(height: 10),
                      fullName.isEmpty
                          ? Text(
                              'profile'.tr(),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF073B7A),
                              ),
                            )
                          : ('Dr. $fullName').trApi(
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF073B7A),
                              ),
                            ),
                      const SizedBox(height: 6),
                      specialization.isEmpty
                          ? Text(
                              'not_specified'.tr(),
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF073B7A),
                              ),
                            )
                          : specialization.trApi(
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF073B7A),
                              ),
                            ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              color: Color(0xFFFFB800),
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '4.8 (${'verified_doctor'.tr()})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF073B7A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Icon(Icons.people, color: Colors.teal),
                          Text(
                            'active_status'.tr(),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF073B7A),
                            ),
                          ),
                          Text(
                            'status_title'.tr(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF073B7A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Icon(Icons.calendar_month, color: Colors.teal),
                          Text(
                            'daily_schedule'.tr(),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF073B7A),
                            ),
                          ),
                          Text(
                            'schedule_title'.tr(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF073B7A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Icon(Icons.star, color: Colors.teal),
                          const Text('4.8'),
                          Text('rating_title'.tr()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: Color(0xFFD9F5F3),
                      child: Icon(
                        Icons.person,
                        color: Color(0xFF00A9B5),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'about_doctor'.tr(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF073B7A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          fullName.isEmpty
                              ? Text(
                                  'about_doctor_sub'.tr(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF078F95),
                                    height: 1.5,
                                  ),
                                )
                              : ('Dr. $fullName - $specialization. ' + 'about_doctor_sub'.tr()).trApi(
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF073B7A),
                                    height: 1.5,
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.medical_services,
                          color: Color(0xFF00A9B5),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'professional_info'.tr(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF073B7A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          color: Color(0xFF00A9B5),
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'specialty'.tr(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF073B7A),
                            ),
                          ),
                        ),
                        specialization.isEmpty
                            ? Text(
                                'not_specified'.tr(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF073B7A),
                                ),
                              )
                            : specialization.trApi(
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF073B7A),
                                ),
                              ),
                      ],
                    ),
                    const Divider(height: 16, color: Color(0xFFE8F0F3)),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Color(0xFF00A9B5),
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'clinic_location'.tr(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF073B7A),
                            ),
                          ),
                        ),
                        clinicAddress.isEmpty
                            ? Text(
                                'not_specified'.tr(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF073B7A),
                                ),
                              )
                            : clinicAddress.trApi(
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF073B7A),
                                ),
                              ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.contact_phone,
                          color: Color(0xFF00A9B5),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'contact_info'.tr(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF073B7A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone,
                          color: Color(0xFF00A9B5),
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'phone_number'.tr(),
                            style: const TextStyle(fontSize: 12, color: Color(0xFF073B7A)),
                          ),
                        ),
                        Text(
                          phoneNumber.isEmpty ? 'not_specified'.tr() : phoneNumber,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF073B7A)),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: Color(0xFFE8F0F3)),
                    Row(
                      children: [
                        const Icon(
                          Icons.email,
                          color: Color(0xFF00A9B5),
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'email_address'.tr(),
                            style: const TextStyle(fontSize: 12, color: Color(0xFF073B7A)),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            email.isEmpty ? 'not_specified'.tr() : email,
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 12, color: Color(0xFF073B7A)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
