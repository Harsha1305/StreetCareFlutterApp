/// How-to videos: domain, YouTube Data API data source (dio) and repository.
library;

import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import '../../core/result/result.dart';

class Playlist {
  const Playlist(this.id, this.title);
  final String id;
  final String title;

  /// Same playlists as HowToVideosFragment.kt.
  static const all = [
    Playlist('PLh7GZtyt8qiJKRJ0O_oJ5qRlvGeZUH2Zk', 'How to use the app'),
    Playlist('PLh7GZtyt8qiLKwO_WoE0Vmcu6UMV1AtV9', 'Street outreach intro'),
    Playlist('PLh7GZtyt8qiKevwz9gkTs0OyaglNnfUcl', 'Homeless veterans'),
    Playlist('PLh7GZtyt8qiJsEwIitzTaZ2l3aA1Kiyx0', 'Street safety'),
    Playlist('PLh7GZtyt8qiKCy8iYdDzMXttuw6s7fdkP', 'Mental illness'),
  ];
}

class Video {
  const Video({required this.id, required this.title, this.thumbnailUrl});
  final String id;
  final String title;
  final String? thumbnailUrl;

  Uri get watchUrl => Uri.parse('https://www.youtube.com/watch?v=$id');
}

abstract interface class VideoRepository {
  Future<Result<List<Video>>> playlist(String playlistId);
}

/// GET youtube/v3/playlistItems. The API key comes from --dart-define=YOUTUBE_API_KEY.
class YouTubeApiService {
  YouTubeApiService(this._dio);
  final Dio _dio;

  Future<List<Map<String, dynamic>>> playlistItems(String playlistId, {int maxResults = 25}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      'https://www.googleapis.com/youtube/v3/playlistItems',
      queryParameters: {
        'key': AppConfig.youTubeApiKey,
        'part': 'id,contentDetails,snippet',
        'playlistId': playlistId,
        'maxResults': maxResults,
      },
    );
    return [for (final i in (res.data?['items'] as List? ?? const [])) Map<String, dynamic>.from(i as Map)];
  }
}

class VideoRepositoryImpl implements VideoRepository {
  VideoRepositoryImpl(this._api);
  final YouTubeApiService _api;
  final _cache = <String, List<Video>>{};

  @override
  Future<Result<List<Video>>> playlist(String playlistId) async {
    if (AppConfig.youTubeApiKey.isEmpty) {
      return const Failure(AppFailure(FailureKind.unknown, 'YOUTUBE_API_KEY is not set.'));
    }
    final cached = _cache[playlistId];
    if (cached != null) return Success(cached);
    try {
      final items = await _api.playlistItems(playlistId);
      final videos = <Video>[];
      for (final item in items) {
        final snippet = Map<String, dynamic>.from(item['snippet'] as Map? ?? const {});
        final details = Map<String, dynamic>.from(item['contentDetails'] as Map? ?? const {});
        final thumbs = Map<String, dynamic>.from(snippet['thumbnails'] as Map? ?? const {});
        final medium = thumbs['medium'] as Map? ?? thumbs['default'] as Map?;
        final id = details['videoId'] as String?;
        if (id == null) continue;
        videos.add(Video(id: id, title: snippet['title'] as String? ?? '', thumbnailUrl: medium?['url'] as String?));
      }
      _cache[playlistId] = videos;
      return Success(videos);
    } on DioException catch (e) {
      return Failure(AppFailure(FailureKind.network, e.message));
    }
  }
}
