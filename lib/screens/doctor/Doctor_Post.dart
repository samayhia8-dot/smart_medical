import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../Cubit/post_cubit.dart';
import '../../widgets/PostCard.dart';
import '../../widgets/add_post.dart';
import 'package:smart_medication_system/screens/doctor/doctor_translator.dart';

class DoctorPost extends StatefulWidget {
  const DoctorPost({super.key});

  @override
  State<DoctorPost> createState() => _DoctorPostState();
}

class _DoctorPostState extends State<DoctorPost> {
  bool hasNotifications = true;
  String? userProfileImageUrl;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<PostCubit>().loadPosts();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: DoctorTranslator.lang,
      builder: (context, currentLang, child) {
        return Directionality(
          textDirection: currentLang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 60,
              title: Row(
                children: [
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Healix",
                        style: TextStyle(
                            color: Color(0xFF1AA6B0),
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "app_tagline".tr(),
                        style: const TextStyle(
                            color: Color(0xFF1AA6B0),
                            fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                Stack(
                  alignment: Alignment.topRight,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 10, right: 4),
                      child: Icon(Icons.notifications_none_rounded,
                          color: Color(0xFF1AA6B0), size: 25),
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
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.grey,
                  backgroundImage: userProfileImageUrl != null
                      ? NetworkImage(userProfileImageUrl!)
                      : null,
                  child: userProfileImageUrl == null
                      ? const Icon(Icons.person_rounded,
                          color: Colors.white, size: 20)
                      : null,
                ),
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
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1AA6B0),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.article_outlined,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'medical_posts_title'.tr(),
                                  style: const TextStyle(
                                      color: Color(0xFF1B4F7A),
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'medical_posts_sub'.tr(),
                                  style: const TextStyle(
                                      color: Color(0xFF6B8299), fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () async {
                              final cubit = context.read<PostCubit>();

                              final published =
                                  await showModalBottomSheet<bool>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (context) => const AddPostSheet(),
                              );

                              if (published == true) {
                                cubit.refreshPosts();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1AA6B0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.add,
                                      color: Colors.white, size: 18),
                                  const SizedBox(width: 4),
                                  Text(
                                    'add_post_btn'.tr(),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(fontSize: 12),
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
                    const SizedBox(height: 10),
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
                                      return PostCard(post: posts[index]);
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
