import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:timeago/timeago.dart' as timeago;

import 'package:flutter_bloc/flutter_bloc.dart';
import '../Cubit/post_cubit.dart';
import '../Model/api_model.dart';
import '../screens/doctor/doctor_translator.dart';
import '../screens/patient/patient_translator.dart';
import 'comment.dart';

class PostCard extends StatelessWidget {
  final PostModel post;
  final bool isDoctor;

  const PostCard({super.key, required this.post, required this.isDoctor});

  static const _navy = Color(0xFF1B3A57);
  static const _grey = Color(0xFF6B8299);
  static const _teal = Color(0xFF1F8A8A);

  Widget _translateApi(String text, {TextStyle? style}) {
    if (isDoctor) {
      if (DoctorTranslator.lang.value == 'ar') {
        return DoctorTranslateExtension(text).trApi(style: style);
      }
    } else {
      if (PatientTranslator.lang.value == 'ar') {
        return PatientTranslateExtension(text).trApi(style: style);
      }
    }
    return Text(text, style: style);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            Color(0xFFD5EAF4),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 12),
          _buildContent(),
          const Divider(height: 24),
          _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final langVal = isDoctor ? DoctorTranslator.lang.value : PatientTranslator.lang.value;
    final isAr = langVal == 'ar';
    final doctorTitle = post.isDoctorPost
        ? (isAr ? 'د. ${post.sourceName}' : 'Dr. ${post.sourceName}')
        : post.sourceName;
    final badgeTitle = post.isDoctorPost
        ? (isAr ? 'منشور طبيب' : 'Doctor Post')
        : (isAr ? 'محتوى عام' : 'API Content');
    final specTitle = post.isDoctorPost
        ? post.specialization
        : (isAr ? 'معلومات طبية' : 'Medical Information');

    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: const Color(0xFFD5F0F0),
          child: Icon(
            post.isDoctorPost ? Icons.person : Icons.local_hospital,
            color: _teal,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _translateApi(
                doctorTitle,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              _translateApi(
                specTitle,
                style: const TextStyle(color: _grey, fontSize: 12),
              ),
              Text(
                timeago.format(post.publishedAt),
                style: const TextStyle(color: _grey, fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: post.isDoctorPost ? const Color(0xFFD5F0F0) : const Color(0xFFE6DDF7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            badgeTitle,
            style: TextStyle(
              color: post.isDoctorPost ? _teal : const Color(0xFF7B5BB5),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (post.imageUrl.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 120,
              height: 95,
              child: CachedNetworkImage(
                imageUrl: post.imageUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: const Color(0xFFEAF2F5)),
                errorWidget: (context, url, error) => Container(
                  color: const Color(0xFFEAF2F5),
                  child: const Icon(Icons.image_not_supported, color: _grey),
                ),
              ),
            ),
          ),
        if (post.imageUrl.isNotEmpty)
          const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _translateApi(
                post.title,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              _translateApi(
                post.description,
                style: const TextStyle(color: _grey, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.read<PostCubit>().toggleLike(post),
          child: Icon(
            post.isLikedByMe ? Icons.favorite : Icons.favorite_border,
            color: post.isLikedByMe ? Colors.red : _grey,
            size: 22,
          ),
        ),
        const SizedBox(width: 6),
        Text('${post.likesCount}', style: const TextStyle(color: _grey)),
        const SizedBox(width: 20),
        GestureDetector(
          onTap: () async {
            final cubit = context.read<PostCubit>();

            await showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (context) => CommentsSheet(postUrl: post.id),
            );

            cubit.refreshInteractions();
          },
          child: const Icon(Icons.chat_bubble_outline, color: _grey, size: 20),
        ),
        const SizedBox(width: 6),
        Text('${post.commentsCount}', style: const TextStyle(color: _grey)),
        const Spacer(),
      ],
    );
  }
}
