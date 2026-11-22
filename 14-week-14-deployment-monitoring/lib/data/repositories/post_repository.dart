import 'package:dio/dio.dart';

import '../models/post.dart';

class PostRepository {
  PostRepository(this._dio);

  final Dio _dio;
  List<Post>? _cache;

  /// Cache memori singkat: request berulang (mis. pindah tab lalu kembali)
  /// tidak memanggil jaringan lagi. Gunakan [forceRefresh] atau [clearCache]
  /// saat pengguna memang meminta data terbaru.
  Future<List<Post>> fetchPosts({bool forceRefresh = false}) async {
    if (!forceRefresh && _cache != null) {
      return _cache!;
    }

    final response = await _dio.get<List>('/posts');

    final data = response.data ?? [];

    final posts = data
        .whereType<Map<String, dynamic>>()
        .map(Post.fromJson)
        .toList(growable: false);

    _cache = posts;

    return posts;
  }

  void clearCache() {
    _cache = null;
  }
}
