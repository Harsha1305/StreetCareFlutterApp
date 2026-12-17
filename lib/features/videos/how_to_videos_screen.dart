import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/result/result.dart';
import '../../core/theme/sc_colors.dart';
import '../../core/view_model.dart';
import '../../shared/widgets/sc_dialogs.dart';
import 'videos.dart';

class HowToVideosUiState {
  const HowToVideosUiState({this.selected = 0, this.videos = const [], this.isLoading = false, this.error});
  final int selected;
  final List<Video> videos;
  final bool isLoading;
  final String? error;
}

class HowToVideosViewModel extends ViewModel<HowToVideosUiState> {
  HowToVideosViewModel(this._repo) : super(const HowToVideosUiState());
  final VideoRepository _repo;

  /// Bumped by every load; a response from an older load is dropped.
  int _generation = 0;

  /// Shows playlist [index]. Tapping the shown playlist again only reloads it after an error.
  Future<void> select(int index) async {
    if (index == state.selected && (state.isLoading || state.videos.isNotEmpty)) return;
    final gen = ++_generation;
    state = HowToVideosUiState(selected: index, isLoading: true);
    final r = await _repo.playlist(Playlist.all[index].id);
    if (gen != _generation) return; // the user switched playlists meanwhile
    state = switch (r) {
      Success(:final value) => HowToVideosUiState(selected: index, videos: value),
      Failure(:final failure) => HowToVideosUiState(selected: index, error: _message(failure)),
    };
  }

  static String _message(AppFailure f) {
    debugPrint('How-to videos: $f');
    return f.kind == FailureKind.network
        ? "Couldn't load videos. Check your connection and tap the playlist to retry."
        : "Videos aren't available right now.";
  }
}

/// `/help/videos`: the 5 StreetCare playlists; tapping a video opens YouTube.
class HowToVideosScreen extends StatefulWidget {
  const HowToVideosScreen({super.key});

  @override
  State<HowToVideosScreen> createState() => _HowToVideosScreenState();
}

class _HowToVideosScreenState extends State<HowToVideosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<HowToVideosViewModel>().select(0));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HowToVideosViewModel>();
    final s = vm.state;
    return Scaffold(
      appBar: AppBar(title: const Text('How-to Videos')),
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: Playlist.all.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(Playlist.all[i].title),
              selected: s.selected == i,
              onSelected: (_) => vm.select(i),
            ),
          ),
        ),
        Expanded(child: _body(s)),
      ]),
    );
  }

  Widget _body(HowToVideosUiState s) {
    if (s.isLoading) return const Center(child: CircularProgressIndicator());
    if (s.error != null) return ScEmptyState(message: s.error!, icon: Icons.wifi_off);
    if (s.videos.isEmpty) return const ScEmptyState(message: 'No videos in this playlist yet.', icon: Icons.video_library_outlined);
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: s.videos.length,
      itemBuilder: (_, i) => _VideoCard(s.videos[i]),
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard(this.video);
  final Video video;

  Future<void> _open(BuildContext context) async {
    bool opened;
    try {
      opened = await launchUrl(video.watchUrl, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) showScSnack(context, "Couldn't open YouTube. Please try again.");
  }

  @override
  Widget build(BuildContext context) {
    final thumb = video.thumbnailUrl;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (thumb != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                thumb,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(color: ScColors.screen),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(video.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }
}
