
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DoctorProfileScreen extends StatelessWidget {
  const DoctorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login first'),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('doctors')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF00A9B5),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Something went wrong'),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Scaffold(
            body: Center(
              child: Text('Doctor profile not found'),
            ),
          );
        }

        final doctorData = snapshot.data!.data()!;

        final fullName = doctorData['fullName'] ?? 'Doctor';
        final specialization =
            doctorData['specialization'] ?? 'Not specified';
        final email =
            doctorData['email'] ?? currentUser.email ?? 'Not available';
        final clinicAddress =
            doctorData['clinicAddress'] ?? 'Not specified';

        // Years of Experience from Firestore
        final yearsExperience =
            (doctorData['yearsExperience'] as num?)?.toInt() ?? 0;

        final experienceText = yearsExperience == 0
            ? 'Not specified'
            : '$yearsExperience Years';

        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Profile Header
                  Container(
                    width: double.infinity,
                    height: 290,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF00A9B5),
                          Color(0xFFB9F3F3),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 15),

                        Row(
                          children: [
                            const SizedBox(width: 20),
                            IconButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              icon: const Icon(
                                Icons.arrow_back_ios_new,
                                color: Colors.white,
                              ),
                            ),
                            const Expanded(
                              child: Text(
                                'Profile',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 48),
                          ],
                        ),

                        const SizedBox(height: 10),

                        const CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.person,
                            size: 60,
                            color: Color(0xFF00A9B5),
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Dr. $fullName',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF073B7A),
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          specialization,
                          textAlign: TextAlign.center,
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
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star,
                                color: Color(0xFFFFB800),
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              Text(
                                '4.8 (532 reviews)',
                                style: TextStyle(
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

                  // Statistics (still static)
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: _cardDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.people,
                                color: Colors.teal,
                              ),
                              const Text(
                                '2.5K+',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF073B7A),
                                ),
                              ),
                              const Text(
                                'Total Patients',
                                textAlign: TextAlign.center,
                                style: TextStyle(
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
                              const Icon(
                                Icons.calendar_month,
                                color: Colors.teal,
                              ),
                              const Text('1.2K+'),
                              const Text('Appointments'),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.teal,
                              ),
                              const Text('4.8'),
                              const Text('Rating'),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.workspace_premium,
                                color: Colors.teal,
                              ),
                              Text('$yearsExperience'),
                              const Text('Years Exp.'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // About Doctor
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: _cardDecoration(),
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
                              const Text(
                                'About Doctor',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF073B7A),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Dr. $fullName is a $specialization.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF073B7A),
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Read More',
                                      style: TextStyle(
                                        color: Color(0xFF00A9B5),
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(width: 5),
                                    Icon(
                                      Icons.keyboard_arrow_down,
                                      color: Color(0xFF00A9B5),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Professional Information
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.medical_services,
                              color: Color(0xFF00A9B5),
                              size: 20,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Professional Information',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF073B7A),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        _infoRow(
                          icon: Icons.star,
                          title: 'Specialty',
                          value: specialization,
                        ),

                        const Divider(
                          height: 16,
                          color: Color(0xFFE8F0F3),
                        ),

                        _infoRow(
                          icon: Icons.workspace_premium,
                          title: 'Experience',
                          value: experienceText,
                        ),

                        const Divider(
                          height: 16,
                          color: Color(0xFFE8F0F3),
                        ),

                        _infoRow(
                          icon: Icons.location_on,
                          title: 'Clinic Location',
                          value: clinicAddress,
                        ),

                        const Divider(
                          height: 16,
                          color: Color(0xFFE8F0F3),
                        ),

                        _infoRow(
                          icon: Icons.access_time,
                          title: 'Working Hours',
                          value: 'Sat - Thu, 9:00 AM - 5:00 PM',
                        ),
                      ],
                    ),
                  ),

                  // Contact Information
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.contact_phone,
                              color: Color(0xFF00A9B5),
                              size: 20,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Contact Information',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF073B7A),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        _infoRow(
                          icon: Icons.email,
                          title: 'Email Address',
                          value: email,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withValues(alpha: 0.10),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  static Widget _infoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF00A9B5),
          size: 18,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF073B7A),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF073B7A),
            ),
          ),
        ),
      ],
    );
  }
}
