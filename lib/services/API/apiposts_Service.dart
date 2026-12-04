import 'dart:math';

import 'package:dio/dio.dart';
import 'package:smart_medication_system/Firebase/firestore/keys.dart';

import '../../Model/api_model.dart';

class PostsApiService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://gnews.io/api/v4',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  static const List<String> _topics = [
    'disease treatment',
    'chronic illness treatment',
    'diabetes management treatment',
    'heart disease prevention',
    'medication guide',
    'prescription medications',
    'pharmaceutical drugs',
    'vitamins and supplements',
    'healthy food nutrition',
    'healthy diet benefits',
    'healthy food recipes',
    'blood pressure treatment',
    'immune system health',
    'healthy eating wellness',
  ];

  List<PostModel> _removeDuplicates(List<PostModel> posts) {
    final List<PostModel> result = [];
    final ids = <String>{};
    final titles = <String>{};

    for (var post in posts) {
      final title = post.title.toLowerCase().trim();

      if (!ids.contains(post.id) && !titles.contains(title)) {
        ids.add(post.id);
        titles.add(title);
        result.add(post);
      }
    }

    return result;
  }

  Future<List<PostModel>> _request(Map<String, dynamic> params) async {
    try {
      await Keys.load();
      params['lang'] = 'en';
      params['max'] = 10;
      if (Keys.gnews.isNotEmpty) {
        params['apikey'] = Keys.gnews;
      }

      final response = await _dio.get('/search', queryParameters: params);
      final articles = (response.data['articles'] as List?) ?? [];

      return _removeDuplicates(articles
          .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
          .where((p) => p.title.isNotEmpty)
          .toList());
    } catch (e) {
      print('PostsApiService error: $e');
      return [];
    }
  }

  Future<List<PostModel>> fetchPosts() async {
    final random = Random();
    final topic = _topics[random.nextInt(_topics.length)];
    final sortBy = random.nextBool() ? 'publishedAt' : 'relevance';

    final posts = await _request({'q': topic, 'sortby': sortBy});
    posts.shuffle(random);
    return posts;
  }

  Future<List<PostModel>> searchPosts(String query) async {
    return await _request({'q': query});
  }
}
