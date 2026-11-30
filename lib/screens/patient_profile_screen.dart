
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  List<Map<String, dynamic>> _allergies = [];
  List<Map<String, dynamic>> _medications = [];

  String _value(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Not added yet';
    }
    return value.toString();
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

      setState(() {
        _fullName = _value(data['fullName']);
        _email = _value(data['email']);
        _phoneNumber = _value(data['phoneNumber']);
        _patientId = user.uid;

        _dateOfBirth = _value(data['dateOfBirth']);
        _gender = _value(data['gender']);
        _bloodType = _value(data['bloodType']);
        _height = _value(data['height']);
        _weight = _value(data['weight']);

        _chronicConditions = _value(data['chronicConditions']);
        _doctorId = _value(data['doctorId']);
        _lastCheckup = _value(data['lastCheckup']);
        _address = _value(data['address']);
        _status = _value(data['status']);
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
    _loadPatientData();
  }

  @override
  Widget build(BuildContext context) {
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
                        const CircleAvatar(
                          radius: 38,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.person,
                            size: 45,
                            color: Color(0xFF078F95),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Patient Profile',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _fullName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Patient ID: $_patientId',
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
                          Text(
                            _status,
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
                title: 'Personal Information',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _infoItem(
                          Icons.calendar_month,
                          'Date of Birth',
                          _dateOfBirth,
                        ),
                      ),
                      Expanded(
                        child: _infoItem(
                          Icons.person_outline,
                          'Gender',
                          _gender,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: _infoItem(
                          Icons.water_drop_outlined,
                          'Blood Type',
                          _bloodType,
                        ),
                      ),
                      Expanded(
                        child: _infoItem(
                          Icons.height,
                          'Height',
                          _height,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _infoItem(
                    Icons.monitor_weight_outlined,
                    'Weight',
                    _weight,
                  ),
                ],
              ),

              // Medical Information
              _sectionCard(
                title: 'Medical Information',
                children: [
                  _infoItem(
                    Icons.medical_information_outlined,
                    'Chronic Conditions',
                    _chronicConditions,
                  ),
                  const SizedBox(height: 20),
                  _infoItem(
                    Icons.person_outline,
                    'Primary Doctor',
                    _doctorName == 'Not added yet'
                        ? _doctorId
                        : _doctorName,
                  ),
                  const SizedBox(height: 20),
                  _infoItem(
                    Icons.calendar_month,
                    'Last Checkup',
                    _lastCheckup,
                  ),
                ],
              ),

              // Contact Information
              _sectionCard(
                title: 'Contact Information',
                children: [
                  _infoItem(
                    Icons.email_outlined,
                    'Email Address',
                    _email,
                  ),
                  const SizedBox(height: 20),
                  _infoItem(
                    Icons.phone_outlined,
                    'Phone Number',
                    _phoneNumber,
                  ),
                  const SizedBox(height: 20),
                  _infoItem(
                    Icons.location_on_outlined,
                    'Address',
                    _address,
                  ),
                ],
              ),

              // Allergies
              _sectionCard(
                title: 'Allergies',
                children: [
                  if (_allergies.isEmpty)
                    _emptyMessage('No allergies recorded')
                  else
                    ..._allergies.map((allergy) {
                      final name = _value(allergy['name']);
                      final riskLevel =
                      _value(allergy['riskLevel']);

                      return Padding(
                        padding:
                        const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFE59A32),
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF183F59),
                                ),
                              ),
                            ),
                            Container(
                              padding:
                              const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0E5),
                                borderRadius:
                                BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$riskLevel Risk',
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
                title: 'Current Medications',
                children: [
                  if (_medications.isEmpty)
                    _emptyMessage('No medications recorded')
                  else
                    ..._medications.map((medication) {
                      final name =
                      _value(medication['name']);
                      final dosage =
                      _value(medication['dosage']);
                      final frequency =
                      _value(medication['frequency']);

                      return Padding(
                        padding:
                        const EdgeInsets.only(bottom: 18),
                        child: _pillInfoItem(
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

      // Bottom Navigation Bar
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF078F95),
        unselectedItemColor: const Color(0xFF9EADB3),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: _pillIcon(const Color(0xFF9EADB3)),
            activeIcon: _pillIcon(const Color(0xFF078F95)),
            label: 'Medications',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.article_outlined),
            activeIcon: Icon(Icons.article),
            label: 'Medical Posts',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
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
  Widget _infoItem(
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
              Text(
                value,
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
  Widget _pillInfoItem(String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pillIcon(const Color(0xFF078F95)),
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
              Text(
                value,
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
