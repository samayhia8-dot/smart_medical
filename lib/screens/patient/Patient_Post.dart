import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../Cubit/post_cubit.dart';
import '../../widgets/wave_appbar.dart';
import '../../widgets/PostCard.dart';
import 'patient_translator.dart';

class posts extends StatefulWidget {
  const posts({super.key});

  @override
  State<posts> createState() => _postsState();
}

class _postsState extends State<posts> {
  bool hasNotifications = true;
  String? localBase64Image;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLocalProfileImage();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final state = context.read<PostCubit>().state;
        if (state is PostInitial) {
          context.read<PostCubit>().loadPosts();
        }
      }
    });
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

  Widget _userAvatarWidget() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const CircleAvatar(
        radius: 20,
        backgroundColor: Colors.grey,
        backgroundImage: AssetImage('assets/images/Patient.png'),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('patients').doc(uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        final imageUrl = (data['imageUrl'] ?? data['profileImageUrl'] ?? '').toString();

        ImageProvider photo;
        if (localBase64Image != null && localBase64Image!.isNotEmpty) {
          photo = MemoryImage(base64Decode(localBase64Image!));
        } else if (imageUrl.startsWith('data:image')) {
          final cleanBase64 = imageUrl.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '');
          photo = MemoryImage(base64Decode(cleanBase64));
        } else if (imageUrl.startsWith('http')) {
          photo = NetworkImage(imageUrl);
        } else {
          photo = const AssetImage('assets/images/Patient.png');
        }

        return CircleAvatar(
          radius: 20,
          backgroundColor: Colors.grey,
          backgroundImage: photo,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: PatientTranslator.lang,
      builder: (context, currentLang, child) {
        return Directionality(
          textDirection: currentLang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              toolbarHeight: 72,
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(24),
                child: SizedBox(height: 24),
              ),
              flexibleSpace: WaveBackground(),
              title: Row(
                children: [
                  const SizedBox(width: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Healix",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "app_tagline".tr(),
                        style: const TextStyle(
                            color: Color(0xFFD0EDEE),
                            fontSize: 12,
                            fontWeight: FontWeight.w500),
                      )
                    ],
                  )
                ],
              ),
              actions: [
                Stack(
                  alignment: Alignment.topRight,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 10, right: 4),
                      child: Icon(Icons.notifications_none_rounded,
                          color: Colors.white, size: 25),
                    ),
                    if (hasNotifications)
                      Positioned(
                        right: 6,
                        top: 10,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                _userAvatarWidget(),
                const SizedBox(width: 12),
              ],
            ),
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white,
                    Color(0xFFD5EAF4),
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          FocusScope.of(context).unfocus();
                          context.read<PostCubit>().searchPosts(value);
                        },
                        decoration: InputDecoration(
                          hintText: 'search_hint'.tr(),
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: const Color(0xFFD5EAF4),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: BlocBuilder<PostCubit, PostState>(
                        builder: (context, state) {
                          return switch (state) {
                            PostInitial() || PostLoading() => const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.black54,
                                ),
                              ),
                            PostError(:final message) => Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(message),
                                    const SizedBox(height: 12),
                                    ElevatedButton(
                                      onPressed: () =>
                                          context.read<PostCubit>().loadPosts(),
                                      child: Text('retry'.tr()),
                                    ),
                                  ],
                                ),
                              ),
                            PostSuccess(:final posts) when posts.isEmpty =>
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('no_results_found'.tr()),
                                    const SizedBox(height: 12),
                                    ElevatedButton(
                                      onPressed: () =>
                                          context.read<PostCubit>().loadPosts(),
                                      child: Text('retry'.tr()),
                                    ),
                                  ],
                                ),
                              ),
                            PostSuccess(:final posts, :final isLoadingMore) =>
                              RefreshIndicator(
                                onRefresh: () =>
                                    context.read<PostCubit>().refreshPosts(),
                                color: Colors.black54,
                                child: NotificationListener<ScrollNotification>(
                                  onNotification: (notification) {
                                    final metrics = notification.metrics;
                                    if (metrics.pixels >=
                                        metrics.maxScrollExtent - 300) {
                                      context.read<PostCubit>().loadMore();
                                    }
                                    return false;
                                  },
                                  child: ListView.builder(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    itemCount:
                                        posts.length + (isLoadingMore ? 1 : 0),
                                    itemBuilder: (context, index) {
                                      if (index == posts.length) {
                                        return const Padding(
                                          padding: EdgeInsets.all(16),
                                          child: Center(
                                              child: CircularProgressIndicator(
                                            color: Colors.black54,
                                          )),
                                        );
                                      }
                                      return PostCard(post: posts[index], isDoctor: false);
                                    },
                                  ),
                                ),
                              ),
                          };
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
