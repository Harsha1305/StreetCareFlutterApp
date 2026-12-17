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

  /// 50 is the most one request can return; StreetCare playlists are shorter.
  Future<List<Map<String, dynamic>>> playlistItems(String playlistId, {int maxResults = 50}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      'https://www.googleapis.com/youtube/v3/playlistItems',
      queryParameters: {
        'key': AppConfig.youTubeApiKey,
        'part': 'contentDetails,snippet',
        'playlistId': playlistId,
        'maxResults': maxResults,
      },
    );
    final items = res.data?['items'];
    return [if (items is List) for (final i in items) if (i is Map) Map<String, dynamic>.from(i)];
  }
}

class VideoRepositoryImpl implements VideoRepository {
  VideoRepositoryImpl(this._api);
  final YouTubeApiService _api;
  final _cache = <String, List<Video>>{};

  /// Titles YouTube gives to videos that were removed or made private.
  static const _unavailable = {'Private video', 'Deleted video'};

  @override
  Future<Result<List<Video>>> playlist(String playlistId) async {
    if (AppConfig.youTubeApiKey.isEmpty) {
      return const Failure(AppFailure(FailureKind.notFound, 'YOUTUBE_API_KEY is not set.'));
    }
    final cached = _cache[playlistId];
    if (cached != null) return Success(cached);
    try {
      final videos = [
        for (final item in await _api.playlistItems(playlistId))
          if (_video(item) case final video?) video,
      ];
      _cache[playlistId] = videos;
      return Success(videos);
    } on DioException catch (e) {
      return Failure(AppFailure(FailureKind.network, e.message));
    } catch (e) {
      // An unexpected response shape: fail instead of leaving the screen loading.
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }

  /// One playlist item, or null if it has no video id or the video is unavailable.
  static Video? _video(Map<String, dynamic> item) {
    final snippet = item['snippet'] is Map ? item['snippet'] as Map : const {};
    final details = item['contentDetails'] is Map ? item['contentDetails'] as Map : const {};
    final thumbs = snippet['thumbnails'] is Map ? snippet['thumbnails'] as Map : const {};
    final thumb = (thumbs['medium'] ?? thumbs['default']) as Map?;
    final id = details['videoId'];
    final title = snippet['title'] is String ? snippet['title'] as String : '';
    if (id is! String || id.isEmpty || _unavailable.contains(title)) return null;
    return Video(id: id, title: title, thumbnailUrl: thumb?['url'] as String?);
  }
}
