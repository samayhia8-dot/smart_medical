import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'patient_translator.dart';

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key});

  @override
  State<PatientProfileScreen> createState() =>
      _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  bool _isLoading = true;

  String _fullName = '';
  String _email = '';
  String _phoneNumber = '';
  String _patientId = '';
  String _profileImageUrl = '';
  String _dateOfBirth = '';
  String _gender = '';
  String _bloodType = '';
  String _height = '';
  String _weight = '';
  String _chronicConditions = '';
  String _doctorId = '';
  String _doctorName = '';
  String _lastCheckup = '';
  String _address = '';
  String _status = '';
  String? _localBase64Image;

  List<Map<String, dynamic>> _allergies = [];
  List<Map<String, dynamic>> _medications = [];

  String _value(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'not_added_yet'.tr();
    }
    return value.toString();
  }

  Future<void> _loadLocalProfileImage() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    final savedBase64 = prefs.getString('local_profile_image_$uid');
    if (savedBase64 != null && savedBase64.isNotEmpty && mounted) {
      setState(() {
        _localBase64Image = savedBase64;
      });
    }
  }

  ImageProvider _parseAvatar(String imageUrl) {
    if (_localBase64Image != null && _localBase64Image!.isNotEmpty) {
      return MemoryImage(base64Decode(_localBase64Image!));
    } else if (imageUrl.startsWith('data:image')) {
      final cleanBase64 = imageUrl.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '');
      return MemoryImage(base64Decode(cleanBase64));
    } else if (imageUrl.startsWith('http')) {
      return NetworkImage(imageUrl);
    }
    return const AssetImage('assets/images/Patient.png');
  }

  Future<void> _loadPatientData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final patientRef = FirebaseFirestore.instance
          .collection('patients')
          .doc(user.uid);

      final document = await patientRef.get();

      if (!document.exists) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final data = document.data() ?? {};

      if (!mounted) return;

      final tagId = user.uid.length > 5
          ? user.uid.substring(0, 5).toUpperCase()
          : user.uid.toUpperCase();

      setState(() {
        _fullName = _value(data['fullName']);
        _email = _value(data['email']);
        _phoneNumber = _value(data['phoneNumber']);
        _patientId = '#P-$tagId';
        _profileImageUrl = (data['profileImageUrl'] ?? data['imageUrl'] ?? '').toString();

        _dateOfBirth = _value(data['dateOfBirth'] ?? data['dob']);
        _gender = _value(data['gender']);
        _bloodType = _value(data['bloodType']);
        _height = data['height'] != null ? '${data['height']} cm' : 'not_added_yet'.tr();
        _weight = data['weight'] != null ? '${data['weight']} kg' : 'not_added_yet'.tr();

        _chronicConditions = _value(data['chronicConditions']);
        _doctorId = _value(data['doctorId']);
        _lastCheckup = _value(data['lastCheckup']);
        _address = _value(data['address']);
        _status = (data['status'] ?? 'active'.tr()).toString();
      });

      // Load doctor's name if doctorId is a Firestore document ID.
      final doctorId = data['doctorId']?.toString().trim() ?? '';

      if (doctorId.isNotEmpty) {
        final doctorDocument = await FirebaseFirestore.instance
            .collection('doctors')
            .doc(doctorId)
            .get();

        if (doctorDocument.exists && mounted) {
          final doctorData = doctorDocument.data() ?? {};
          setState(() {
            _doctorName = _value(doctorData['fullName']);
          });
        }
      }

      // Load allergies.
      final allergiesSnapshot = await patientRef
          .collection('allergies')
          .get();

      if (!mounted) return;

      setState(() {
        _allergies = allergiesSnapshot.docs
            .map((doc) => doc.data())
            .toList();
      });

      // Load medications.
      final medicationsSnapshot = await patientRef
          .collection('medications')
          .get();

      if (!mounted) return;

      setState(() {
        _medications = medicationsSnapshot.docs
            .map((doc) => doc.data())
            .toList();
      });
    } catch (e) {
      debugPrint('Error loading patient data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadLocalProfileImage();
    _loadPatientData();
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider avatar = _parseAvatar(_profileImageUrl);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F6),
      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF078F95),
          ),
        )
            : SingleChildScrollView(
          child: Column(
            children: [
              // Profile Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF078F95),
                      Color(0xFF16A6A2),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(25),
                    bottomRight: Radius.circular(25),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 38,
                          backgroundColor: Colors.white,
                          child: CircleAvatar(
                            radius: 35,
                            backgroundImage: avatar,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'profile'.tr(),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _fullName.trApi(
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${'patient_id'.tr()}: $_patientId',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Color(0xFF16A36A),
                            size: 17,
                          ),
                          const SizedBox(width: 6),
                          _status.trApi(
                            style: const TextStyle(
                              color: Color(0xFF16A36A),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Personal Information
              _sectionCard(
                title: 'personal_info'.tr(),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _infoItemWidget(
                          Icons.calendar_month,
                          'date_of_birth'.tr(),
                          _dateOfBirth,
                        ),
                      ),
                      Expanded(
                        child: _infoItemWidget(
                          Icons.person_outline,
                          'gender'.tr(),
                          _gender,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: _infoItemWidget(
                          Icons.water_drop_outlined,
                          'blood_type'.tr(),
                          _bloodType,
                        ),
                      ),
                      Expanded(
                        child: _infoItemWidget(
                          Icons.height,
                          'height'.tr(),
                          _height,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _infoItemWidget(
                    Icons.monitor_weight_outlined,
                    'weight'.tr(),
                    _weight,
                  ),
                ],
              ),

              // Medical Information
              _sectionCard(
                title: 'medical_info'.tr(),
                children: [
                  _infoItemWidget(
                    Icons.medical_information_outlined,
                    'chronic_conditions'.tr(),
                    _chronicConditions,
                  ),
                  const SizedBox(height: 20),
                  _infoItemWidget(
                    Icons.person_outline,
                    'primary_doctor'.tr(),
                    _doctorName == 'not_added_yet'.tr()
                        ? (_doctorId.isEmpty ? 'not_added_yet'.tr() : _doctorId)
                        : _doctorName,
                  ),
                  const SizedBox(height: 20),
                  _infoItemWidget(
                    Icons.calendar_month,
                    'last_checkup'.tr(),
                    _lastCheckup,
                  ),
                ],
              ),

              // Contact Information
              _sectionCard(
                title: 'contact_info'.tr(),
                children: [
                  _infoItemWidget(
                    Icons.email_outlined,
                    'email_address'.tr(),
                    _email,
                  ),
                  const SizedBox(height: 20),
                  _infoItemWidget(
                    Icons.phone_outlined,
                    'phone_number'.tr(),
                    _phoneNumber,
                  ),
                  const SizedBox(height: 20),
                  _infoItemWidget(
                    Icons.location_on_outlined,
                    'address'.tr(),
                    _address,
                  ),
                ],
              ),

              // Allergies
              _sectionCard(
                title: 'allergies'.tr(),
                children: [
                  if (_allergies.isEmpty)
                    _emptyMessage('no_allergies'.tr())
                  else
                    ..._allergies.map((allergy) {
                      final name = _value(allergy['name']);
                      final riskLevel = _value(allergy['riskLevel']);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFE59A32),
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: name.trApi(
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF183F59),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0E5),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$riskLevel ${'risk'.tr()}',
                                style: const TextStyle(
                                  color: Color(0xFFD97736),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),

              // Current Medications
              _sectionCard(
                title: 'current_medications'.tr(),
                children: [
                  if (_medications.isEmpty)
                    _emptyMessage('no_medications_recorded'.tr())
                  else
                    ..._medications.map((medication) {
                      final name = _value(medication['name']);
                      final dosage = _value(medication['dosage']);
                      final frequency = _value(medication['frequency']);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: _pillInfoItemWidget(
                          name,
                          '$dosage - $frequency',
                        ),
                      );
                    }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Section Card
  Widget _sectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF4FBFB),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF078F95).withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF078F95),
              ),
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _emptyMessage(String message) {
    return Text(
      message,
      style: const TextStyle(
        color: Color(0xFF81969E),
      ),
    );
  }

  // Regular Information Item
  Widget _infoItemWidget(
      IconData icon,
      String title,
      String value,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: const Color(0xFF078F95),
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF81969E),
                ),
              ),
              const SizedBox(height: 5),
              value.trApi(
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF183F59),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Medication Item
  Widget _pillInfoItemWidget(String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pillIcon(const Color(0xFF078F95)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title.trApi(
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF183F59),
                ),
              ),
              const SizedBox(height: 5),
              value.trApi(
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF81969E),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Custom Pill Icon
  Widget _pillIcon(Color color) {
    return Transform.rotate(
      angle: -0.7,
      child: Container(
        width: 25,
        height: 13,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: color,
            width: 1.8,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                  ),
                ),
              ),
            ),
            Container(
              width: 1.5,
              color: color,
            ),
            const Expanded(
              child: SizedBox(),
            ),
          ],
        ),
      ),
    );
  }
}
